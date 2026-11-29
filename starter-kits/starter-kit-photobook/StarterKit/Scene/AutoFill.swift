import Foundation
import IMGLYEngine

extension Engine {
  /// Fills the empty photo slots of the book with `photos`. The photos reach the pages in their order, and within a
  /// page each photo goes to the slot whose shape crops it least. Each photo is placed once, so slots stay empty
  /// when the photos run out.
  func autoFillPhotos(_ photos: [PhotobookPhoto]) throws {
    var next = 0
    for page in try scene.getPages() {
      guard next < photos.count else { return }
      let slots = try visuallySorted(childrenTree(page))
        .filter { try isUnfilledImageSlot($0) }
        .prefix(photos.count - next)
      let pagePhotos = Array(photos[next ..< next + slots.count])
      next += slots.count
      for (slot, photo) in try matchPhotosToSlots(Array(slots), pagePhotos) {
        try setPhotoFill(slot, PhotoFill(imageFileURI: photo.url.absoluteString, sourceSet: []))
      }
    }
  }

  /// Pairs each photo with the slot of the most similar shape. Sorting both by aspect ratio on a logarithmic scale,
  /// so 2:1 and 1:2 are as far from square, and pairing them in order gives the smallest total mismatch. Without a
  /// known size for every photo and slot, the reading order stays.
  private func matchPhotosToSlots(
    _ slots: [DesignBlockID],
    _ photos: [PhotobookPhoto],
  ) throws -> [(DesignBlockID, PhotobookPhoto)] {
    let slotRatios = try slots.map { try log(block.getFrameWidth($0) / block.getFrameHeight($0)) }
    let photoRatios = photos.map { log(Float($0.width) / Float($0.height)) }
    guard (slotRatios + photoRatios).allSatisfy(\.isFinite) else { return Array(zip(slots, photos)) }
    let slotOrder = slots.indices.sorted { slotRatios[$0] < slotRatios[$1] }
    let photoOrder = photos.indices.sorted { photoRatios[$0] < photoRatios[$1] }
    return zip(slotOrder, photoOrder).map { (slots[$0], photos[$1]) }
  }

  /// Replaces the caption placeholders with `captions`, page by page and top to bottom, so the same book always
  /// reads the same. The captions repeat when they run out.
  func autoFillCaptions(_ captions: [String]) throws {
    guard !captions.isEmpty else { return }
    var next = 0
    for page in try scene.getPages() {
      for text in try visuallySorted(childrenTree(page)) {
        guard try block.getType(text) == DesignBlockType.text.rawValue, try isPlaceholderText(text) else { continue }
        try block.setString(text, property: "text/text", value: captions[next % captions.count])
        next += 1
      }
    }
  }
}
