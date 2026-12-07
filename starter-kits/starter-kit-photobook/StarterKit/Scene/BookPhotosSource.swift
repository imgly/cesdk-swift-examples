import Foundation
import IMGLYEngine

/// The photos of the open book, which the photo library and "Replace" show first.
///
/// A photo belongs in a slot of the layout, so tapping one in the "Photos" library fills the first empty slot of the
/// current page instead of adding a loose photo. "Replace" keeps the default behavior.
/// ``PhotoRollSlotSource`` does the same for the photo roll.
final class BookPhotosSource: NSObject, AssetSource {
  static let id = "ly.img.photobook.photos"

  private weak var engine: Engine?
  private let urls: [URL]
  private let onNoEmptySlot: @MainActor @Sendable () -> Void

  /// - Parameter onNoEmptySlot: Invoked when a photo is tapped on a page that has no empty slot.
  @MainActor
  init(engine: Engine, photos: [PhotobookPhoto], onNoEmptySlot: @escaping @MainActor @Sendable () -> Void) {
    self.engine = engine
    self.onNoEmptySlot = onNoEmptySlot
    var seen = Set<URL>()
    urls = photos.map(\.url).filter { seen.insert($0).inserted }
    super.init()
  }

  nonisolated var id: String {
    Self.id
  }

  nonisolated var supportedMIMETypes: [String]? {
    ["image/jpeg", "image/png", "image/heic", "image/webp"]
  }

  nonisolated var credits: AssetCredits? {
    nil
  }

  nonisolated var license: AssetLicense? {
    nil
  }

  func findAssets(queryData: AssetQueryData) async throws -> AssetQueryResult {
    let from = queryData.page * queryData.perPage
    let page = urls.dropFirst(from).prefix(queryData.perPage)
    return AssetQueryResult(
      assets: page.map(asset(for:)),
      currentPage: queryData.page,
      nextPage: from + page.count < urls.count ? queryData.page + 1 : -1,
      total: urls.count,
    )
  }

  @MainActor
  func apply(asset: AssetResult) async throws -> NSNumber? {
    guard let engine, let uri = asset.meta?["uri"] else { return nil }
    let filled = try await engine.fillFirstEmptySlot { slot in
      try engine.setPhotoFill(slot, PhotoFill(imageFileURI: uri, sourceSet: []))
    }
    if !filled {
      onNoEmptySlot()
    }
    // No new block was created.
    return nil
  }

  private func asset(for url: URL) -> AssetResult {
    AssetResult(
      id: url.absoluteString,
      meta: [
        "uri": url.absoluteString,
        "thumbUri": url.absoluteString,
        "kind": "image",
        "blockType": DesignBlockType.graphic.rawValue,
        "fillType": FillType.image.rawValue,
        "shapeType": ShapeType.rect.rawValue,
      ],
      context: AssetContext(sourceID: Self.id),
    )
  }
}
