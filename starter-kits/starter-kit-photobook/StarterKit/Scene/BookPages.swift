import IMGLYEngine

/// The kinds that a style scene gives its jacket pages.
enum PhotobookPageKind {
  static let cover = "photobook/cover"
  static let spine = "photobook/spine"
  static let back = "photobook/back"
}

/// Marks the pages the kit has set up with the page's own id, so a page from "Add Page" can be told apart.
/// "Duplicate" copies the metadata, so on a duplicate the id names the page it was copied from.
private let pageMetadataKey = "ly.img.photobook.page"

/// The scopes a page from "Add Page" gets, so it can be selected, deleted and duplicated like a book page.
private let addedPageGrants = ["editor/select", "lifecycle/destroy", "lifecycle/duplicate"]

/// The scopes a page from "Add Page" loses: its color belongs to the style.
private let addedPageDenials = ["stroke/change", "fill/change"]

/// The bleed of a page, which the PDF export turns on.
private let pageMargins = ["page/margin/top", "page/margin/bottom", "page/margin/left", "page/margin/right"]

extension Engine {
  /// Sets up a style scene that was just loaded: the size of pages added later, the selectable pages, the caption
  /// placeholders and the empty photo slots.
  func prepareStyleScene(format: PhotobookFormat) throws {
    guard let scene = try scene.get() else { return }
    // The style scenes leave this size at the spine's width. "Add Page" copies the size of the current page instead,
    // so `adoptNewPages` sets the size of an added page too.
    try block.setFloat(scene, property: "scene/pageDimensions/width", value: format.widthMM)
    try block.setFloat(scene, property: "scene/pageDimensions/height", value: format.heightMM)
    // The template denies selecting pages, but the pages overview and "Change Layout" need it.
    for page in try self.scene.getPages() {
      try block.setScopeEnabled(page, key: "editor/select", enabled: true)
      try block.setMetadata(page, key: pageMetadataKey, value: String(page))
    }
    try stampDefaultTexts()
    for slot in try photoBlocks() where try isUnfilledImageSlot(slot) {
      try setPlaceholderState(slot, isPlaceholder: true)
    }
  }

  /// Sets up the pages that "Add Page" or "Duplicate" created since the last call.
  /// - Parameter format: The format of the book, whose size a page from "Add Page" takes.
  /// - Returns: The pages that were set up.
  func adoptNewPages(format: PhotobookFormat) throws -> [DesignBlockID] {
    let allPages = try scene.getPages()
    // A page from "Add Page" has the engine's default bleed, not the style's, so it takes that of a page the kit has
    // set up, an inside page if one is left.
    let setUpPages = try allPages.filter { try pageMarker($0) == String($0) }
    let bleedSource = try setUpPages.first { try !isJacketPage($0) } ?? setUpPages.first
    let pages = try allPages.filter { try pageMarker($0) != String($0) }
    for page in pages {
      if let source = try pageMarker(page).flatMap(DesignBlockID.init), block.isValid(source), try isPage(source) {
        // The editor's Adopter role enables every scope on a duplicate, so the source's scopes are copied.
        try copyScopes(from: source, to: page)
        // The photos waiting on the source stay there, otherwise a larger layout places them twice.
        try clearStash(page)
      } else {
        for scope in addedPageGrants {
          try block.setScopeEnabled(page, key: scope, enabled: true)
        }
        for scope in addedPageDenials {
          try block.setScopeEnabled(page, key: scope, enabled: false)
        }
        // "Add Page" copies the size of the current page, which can be the spine.
        try block.setWidth(page, value: format.widthMM)
        try block.setHeight(page, value: format.heightMM)
        if let bleedSource {
          for margin in pageMargins {
            try block.setFloat(page, property: margin, value: block.getFloat(bleedSource, property: margin))
          }
        }
      }
      try block.setMetadata(page, key: pageMetadataKey, value: String(page))
    }
    return pages
  }

  private func pageMarker(_ page: DesignBlockID) throws -> String? {
    try block.hasMetadata(page, key: pageMetadataKey) ? block.getMetadata(page, key: pageMetadataKey) : nil
  }

  /// Gives `target` and its descendants the scopes of `source` and its descendants, which have the same structure.
  private func copyScopes(from source: DesignBlockID, to target: DesignBlockID) throws {
    let scopes = editor.findAllScopes()
    for (from, to) in try zip([source] + childrenTree(source), [target] + childrenTree(target)) {
      for scope in scopes {
        try block.setScopeEnabled(to, key: scope, enabled: block.isScopeEnabled(from, key: scope))
      }
    }
  }

  /// Whether `page` is the cover, the spine or the back, which stay in place.
  func isJacketPage(_ page: DesignBlockID) throws -> Bool {
    try [PhotobookPageKind.cover, PhotobookPageKind.spine, PhotobookPageKind.back].contains(block.getKind(page))
  }

  /// Puts the cover first and the spine and the back last, after the pages overview moved a page past them. Its
  /// "Move Up", "Move Down" and "Add Page" buttons cannot be limited, so the order is repaired instead.
  /// - Returns: Whether a page moved.
  @discardableResult
  func keepJacketInPlace() throws -> Bool {
    let pages = try scene.getPages()
    guard let first = pages.first, let stack = try block.getParent(first) else { return false }
    let cover = try pages.first { try block.getKind($0) == PhotobookPageKind.cover }
    let spine = try pages.first { try block.getKind($0) == PhotobookPageKind.spine }
    let back = try pages.first { try block.getKind($0) == PhotobookPageKind.back }
    let inside = pages.filter { $0 != cover && $0 != spine && $0 != back }
    let order = [cover].compactMap(\.self) + inside + [spine, back].compactMap(\.self)
    guard order != pages else { return false }
    for (index, page) in order.enumerated() {
      try block.insertChild(into: stack, child: page, at: index)
    }
    return true
  }

  /// Shows every page. The spine is narrower than the pages, so the engine turns the page carousel off, and the page
  /// editor then hides every page but the current one. The pages overview renders its thumbnails from the scene, so
  /// it needs all pages visible; the page editor hides them again when it opens.
  func showAllPages() throws {
    for page in try scene.getPages() {
      let allowed = try block.isScopeEnabled(page, key: "layer/visibility")
      try block.setScopeEnabled(page, key: "layer/visibility", enabled: true)
      try block.setVisible(page, visible: true)
      try block.setScopeEnabled(page, key: "layer/visibility", enabled: allowed)
    }
  }
}
