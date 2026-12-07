import Foundation
import IMGLYEngine

/// The asset source with the page layouts of the open book.
let photobookLayoutsSourceID = "ly.img.photobook.layouts"

/// A page layout: a page of photo slots and texts, stored as a `.blocks` file.
struct PageLayout: Identifiable, Hashable {
  let id: String
  let group: String
  let thumbnail: URL
  let blocks: URL
}

extension Engine {
  /// Adds the layouts for `format` as the asset source ``photobookLayoutsSourceID``. Layouts are designed for one
  /// page format, so a square book is not offered portrait layouts.
  func loadLayouts(content: PhotobookContent, format: PhotobookFormat) async throws {
    let (data, _) = try await URLSession.shared.data(from: content.layouts(format: format))
    // The source id is fixed, so the layout picker finds the layouts of every format.
    guard var json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
    json["id"] = photobookLayoutsSourceID
    guard let withID = try String(bytes: JSONSerialization.data(withJSONObject: json), encoding: .utf8) else { return }
    if asset.findAllSources().contains(photobookLayoutsSourceID) {
      try asset.removeSource(sourceID: photobookLayoutsSourceID)
    }
    _ = try asset.addLocalAssetSourceFromJSON(withID, basePath: content.layoutsBaseURL.absoluteString)
  }

  /// The layouts of ``photobookLayoutsSourceID``, grouped by their number of photos. The groups are in the order
  /// "Titles", "1 Image", "2 Images" and so on.
  func findLayouts() async throws -> [(group: String, layouts: [PageLayout])] {
    let result = try await asset.findAssets(
      sourceID: photobookLayoutsSourceID,
      query: .init(query: nil, page: 0, perPage: 1000),
    )
    let layouts = result.assets.compactMap { asset -> PageLayout? in
      guard let blocks = asset.meta?["uri"].flatMap(URL.init(string:)),
            let thumbnail = asset.meta?["thumbUri"].flatMap(URL.init(string:)) else { return nil }
      return PageLayout(id: asset.id, group: asset.groups?.first ?? "", thumbnail: thumbnail, blocks: blocks)
    }
    let groups = Dictionary(grouping: layouts, by: \.group)
    let photoCount = { (group: String) in Int(group.prefix { $0.isNumber }) ?? 0 }
    return groups.keys
      .sorted { (photoCount($0), $0) < (photoCount($1), $1) }
      .map { (group: $0, layouts: groups[$0] ?? []) }
  }

  /// Applies `layout` to `page`: the page's blocks are replaced by the layout's, the user's text is carried over
  /// slot by slot, and the photos move to the new slots in reading order with their filters, adjustments and blur.
  /// Each photo is fitted to its new slot, so its crop is reset. Photos that no longer fit wait in the page's stash
  /// without their edits, and empty slots take photos from it. Creates one undo step.
  func applyLayout(_ layout: PageLayout, to page: DesignBlockID) async throws {
    // The layout's fonts and images sit beside its blocks file, so the engine resolves them against its URL.
    guard let layoutPage = try await block.load(from: layout.blocks).first else { return }
    try stampDefaultTexts(childrenTree(layoutPage))
    // The page can be deleted while the layout loads.
    guard block.isValid(page) else {
      try block.destroy(layoutPage)
      return
    }
    try replaceContent(of: page, with: layoutPage)
    // Without a load the moved photos keep showing the loading look until something else redraws them. The load throws
    // when a photo cannot load, but the layout change is done, so it still gets its undo step. The photo shows as
    // failed on the page.
    try? await block.forceLoadResources([page])
    try editor.addUndoStep()
  }

  /// The part of ``applyLayout(_:to:)`` that needs deleting and copying effects allowed. It has no `await`, so no
  /// other code runs while the scopes are raised.
  private func replaceContent(of page: DesignBlockID, with layoutPage: DesignBlockID) throws {
    let oldStash = try getStash(page)
    let raisedScopes = ["lifecycle/destroy", "lifecycle/duplicate", "appearance/effect", "appearance/blur"]
    let scopes = try raisedScopes.map { try (key: $0, value: editor.getGlobalScope(key: $0)) }
    for scope in raisedScopes {
      try editor.setGlobalScope(key: scope, value: .allow)
    }
    var oldPage: DesignBlockID?
    var applied = false
    defer {
      // The temporary pages and the raised scope must not outlive a failure.
      if let oldPage, block.isValid(oldPage) {
        if !applied {
          try? restore(page, from: oldPage, stash: oldStash)
        }
        try? block.destroy(oldPage)
      }
      if block.isValid(layoutPage) {
        try? block.destroy(layoutPage)
      }
      for scope in scopes {
        try? editor.setGlobalScope(key: scope.key, value: scope.value)
      }
    }
    // A layout is designed for one page format. A content aware resize reflows it to the page instead of
    // stretching it, and it needs the layout attached to the scene.
    if let parent = try block.getParent(page) {
      try block.appendChild(to: parent, child: layoutPage)
    }
    try block.resizeContentAware([layoutPage], width: block.getWidth(page), height: block.getHeight(page))

    let previous = try block.duplicate(page)
    oldPage = previous
    for child in try block.getChildren(page) {
      try block.destroy(child)
    }
    for child in try block.getChildren(layoutPage) {
      try block.appendChild(to: page, child: child)
    }

    let from = try partition(previous)
    let to = try partition(page)
    try copyTexts(from: from.texts, to: to.texts)
    try movePhotos(from: from.photos, to: to.photos, of: page, stash: oldStash)
    applied = true
  }

  /// Moves the photos of the old slots `from` to the new slots `to` of `page` in reading order. The photos that no
  /// longer fit and the `stash` fill the open slots, and the rest waits in the page's stash.
  private func movePhotos(
    from: [DesignBlockID],
    to: [DesignBlockID],
    of page: DesignBlockID,
    stash: [PhotoFill],
  ) throws {
    // An empty slot has nothing worth carrying over.
    let fromPhotos = try from.filter { try !isUnfilledImageSlot($0) }
    let count = min(fromPhotos.count, to.count)
    for index in 0 ..< count {
      try setPhotoFill(to[index], getPhotoFill(fromPhotos[index]))
      try copyPhotoEdits(from: fromPhotos[index], to: to[index])
    }
    // The overflow comes earlier in the book than the photos that already wait, so it goes first.
    let waiting = try fromPhotos.dropFirst(count).map { try getPhotoFill($0) } + stash
    let openSlots = Array(to.dropFirst(count))
    for (slot, photo) in zip(openSlots, waiting) {
      try setPhotoFill(slot, photo)
    }
    try setStash(page, Array(waiting.dropFirst(openSlots.count)))
    for slot in openSlots where try isUnfilledImageSlot(slot) {
      try setPlaceholderState(slot, isPlaceholder: true)
    }
  }

  /// Puts the blocks of `copy` and the `stash` back on `page` after a failed layout change, so the page does not
  /// stay empty and no photo is lost.
  private func restore(_ page: DesignBlockID, from copy: DesignBlockID, stash: [PhotoFill]) throws {
    guard block.isValid(page) else { return }
    for child in try block.getChildren(page) {
      try block.destroy(child)
    }
    for child in try block.getChildren(copy) {
      try block.appendChild(to: page, child: child)
    }
    try setStash(page, stash)
  }

  private func partition(_ page: DesignBlockID) throws -> (texts: [DesignBlockID], photos: [DesignBlockID]) {
    let children = try visuallySorted(childrenTree(page))
    return try (
      texts: children.filter { try block.getType($0) == DesignBlockType.text.rawValue },
      photos: children.filter { try isPhotoBlock($0) },
    )
  }

  /// Gives `target` copies of the effects of `source`, such as a filter or the adjustments, and of its blur.
  private func copyPhotoEdits(from source: DesignBlockID, to target: DesignBlockID) throws {
    if try block.supportsEffects(source), try block.supportsEffects(target) {
      for effect in try block.getEffects(source) {
        try block.appendEffect(target, effectID: block.duplicate(effect, attachToParent: false))
      }
    }
    // A block that never had a blur returns an invalid handle on some versions, not nil.
    let blur: DesignBlockID? = try block.supportsBlur(source) ? block.getBlur(source) : nil
    if let blur, block.isValid(blur), try block.supportsBlur(target) {
      try block.setBlur(target, blurID: block.duplicate(blur, attachToParent: false))
      try block.setBlurEnabled(target, enabled: block.isBlurEnabled(source))
    }
  }

  /// Copies the user's text with its font and color, slot by slot. Template text stays the new layout's.
  private func copyTexts(from: [DesignBlockID], to: [DesignBlockID]) throws {
    for (source, target) in zip(from, to) {
      let text = try block.getString(source, property: "text/text")
      if try text == getDefaultText(source) {
        continue
      }
      if let fontURL = try URL(string: block.getString(source, property: "text/fontFileUri")) {
        try? block.setFont(target, fontFileURL: fontURL, typeface: block.getTypeface(source))
      }
      try block.setString(target, property: "text/text", value: text)
      let color: Color = try block.getColor(source, property: "fill/solid/color")
      try block.setColor(target, property: "fill/solid/color", color: color)
    }
  }
}

// MARK: - Stash

// The stash: photos that a layout change took off a page, until a layout with enough slots takes them back. It is
// stored in the page's metadata, so undo, redo and deleting the page keep it in step with the page.

private let stashMetadataKey = "photobook/stash"

private struct StashedPhoto: Codable {
  struct StashedSource: Codable {
    let uri: URL
    let width: UInt32
    let height: UInt32
  }

  let imageFileURI: String
  let sourceSet: [StashedSource]
}

extension Engine {
  /// Removes the photos waiting on `page`.
  func clearStash(_ page: DesignBlockID) throws {
    try setStash(page, [])
  }
}

private extension Engine {
  func getStash(_ page: DesignBlockID) throws -> [PhotoFill] {
    guard try block.hasMetadata(page, key: stashMetadataKey) else { return [] }
    let json = try block.getMetadata(page, key: stashMetadataKey)
    return try JSONDecoder().decode([StashedPhoto].self, from: Data(json.utf8)).map { photo in
      PhotoFill(
        imageFileURI: photo.imageFileURI,
        sourceSet: photo.sourceSet.map { Source(uri: $0.uri, width: $0.width, height: $0.height) },
      )
    }
  }

  func setStash(_ page: DesignBlockID, _ photos: [PhotoFill]) throws {
    guard !photos.isEmpty else {
      if try block.hasMetadata(page, key: stashMetadataKey) {
        try block.removeMetadata(page, key: stashMetadataKey)
      }
      return
    }
    let stashed = photos.map { photo in
      StashedPhoto(
        imageFileURI: photo.imageFileURI,
        sourceSet: photo.sourceSet.map { .init(uri: $0.uri, width: $0.width, height: $0.height) },
      )
    }
    guard let json = try String(bytes: JSONEncoder().encode(stashed), encoding: .utf8) else { return }
    try block.setMetadata(page, key: stashMetadataKey, value: json)
  }
}
