import Foundation
import IMGLYEngine

// What counts as placeholder content: a photo slot without a photo, and a caption whose content still equals the
// template text it was stamped with. Auto-fill, the layouts and the validation share these rules.

private let defaultTextMetadataKey = "photobook/defaultText"

/// The template texts of the captions, which "Use examples" replaces and validation reports.
let photobookCaptionDefaults = ["Add a caption", "Write a few lines about these photos."]

/// A photo as an image fill stores it. Both fields are empty when there is no photo.
struct PhotoFill {
  let imageFileURI: String
  let sourceSet: [Source]

  var isEmpty: Bool {
    imageFileURI.isEmpty && sourceSet.isEmpty
  }

  /// Any URI of the photo, or an empty string.
  var uri: String {
    imageFileURI.isEmpty ? sourceSet.first?.uri.absoluteString ?? "" : imageFileURI
  }
}

extension Engine {
  /// The fill of `block`, or nil when it has none. `getFill` returns an optional from CE.SDK 1.88 on and a handle
  /// before, so the result is typed as an optional to build with both.
  func fillBlock(of block: DesignBlockID) throws -> DesignBlockID? {
    let fill: DesignBlockID? = try self.block.getFill(block)
    return fill.flatMap { self.block.isValid($0) ? $0 : nil }
  }

  /// Whether `block` holds a photo. Templates do not always set a block's kind, so the fill decides: a block with
  /// an image fill is a photo slot.
  func isPhotoBlock(_ block: DesignBlockID) throws -> Bool {
    guard try self.block.supportsFill(block) else { return false }
    guard let fill = try fillBlock(of: block) else { return false }
    return try self.block.getType(fill) == FillType.image.rawValue
  }

  func getPhotoFill(_ block: DesignBlockID) throws -> PhotoFill {
    guard let fill = try fillBlock(of: block) else {
      return PhotoFill(imageFileURI: "", sourceSet: [])
    }
    return try PhotoFill(
      imageFileURI: self.block.getString(fill, property: "fill/image/imageFileURI"),
      sourceSet: self.block.getSourceSet(fill, property: "fill/image/sourceSet"),
    )
  }

  /// Writes `photo` into the fill of `block`. A filled slot stops being a placeholder, an emptied one becomes one
  /// again.
  func setPhotoFill(_ block: DesignBlockID, _ photo: PhotoFill) throws {
    guard let fill = try fillBlock(of: block) else { return }
    try self.block.setString(fill, property: "fill/image/imageFileURI", value: photo.imageFileURI)
    try self.block.setSourceSet(fill, property: "fill/image/sourceSet", sourceSet: photo.sourceSet)
    try self.block.resetCrop(block)
    try setPlaceholderState(block, isPlaceholder: photo.isEmpty)
  }

  /// Makes `block` a placeholder or a regular photo. An empty slot shows the editor's placeholder button, which
  /// opens the photo library, so a tap fills it.
  func setPlaceholderState(_ block: DesignBlockID, isPlaceholder: Bool) throws {
    if let fill = try fillBlock(of: block), try self.block.supportsPlaceholderBehavior(fill) {
      try self.block.setPlaceholderBehaviorEnabled(fill, enabled: isPlaceholder)
    }
    try self.block.setPlaceholderControlsOverlayEnabled(block, enabled: isPlaceholder)
    try self.block.setPlaceholderControlsButtonEnabled(block, enabled: isPlaceholder)
    try self.block.setPlaceholderEnabled(block, enabled: isPlaceholder)
  }

  /// Whether `block` is a photo slot without a photo.
  func isUnfilledImageSlot(_ block: DesignBlockID) throws -> Bool {
    try isPhotoBlock(block) && getPhotoFill(block).uri.isEmpty
  }

  /// Every photo slot of the scene.
  func photoBlocks() throws -> [DesignBlockID] {
    try block.find(byType: .graphic).filter { try isPhotoBlock($0) }
  }

  /// Remembers the template text of every text, so a layout change and the validation can tell template text from
  /// the user's own text. "Duplicate" copies the stamps.
  /// - Parameter blocks: The blocks a template just brought in, or nil for every text of the scene. Stamping the
  ///   whole scene later would also stamp text that the user typed.
  func stampDefaultTexts(_ blocks: [DesignBlockID]? = nil) throws {
    for text in try blocks ?? block.find(byType: .text) {
      guard try block.getType(text) == DesignBlockType.text.rawValue,
            try !block.hasMetadata(text, key: defaultTextMetadataKey) else { continue }
      try block.setMetadata(text, key: defaultTextMetadataKey, value: block.getString(text, property: "text/text"))
    }
  }

  /// The template text that `block` was stamped with, or nil.
  func getDefaultText(_ block: DesignBlockID) throws -> String? {
    guard try self.block.hasMetadata(block, key: defaultTextMetadataKey) else { return nil }
    return try self.block.getMetadata(block, key: defaultTextMetadataKey)
  }

  /// Whether `block` is a caption that still shows its template text. Other template text, such as a title, is part
  /// of the design.
  func isPlaceholderText(_ block: DesignBlockID) throws -> Bool {
    guard let defaultText = try getDefaultText(block), photobookCaptionDefaults.contains(defaultText) else {
      return false
    }
    return try self.block.getString(block, property: "text/text") == defaultText
  }
}
