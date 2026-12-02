import Foundation
import IMGLYEditor
import IMGLYEngine

extension Engine {
  /// Puts a photo from the library into the first empty slot of the current page, in reading order, so it never lands
  /// loose on the page. Creates one undo step.
  /// - Parameter apply: Fills the slot it is given.
  /// - Returns: Whether the page had an empty slot.
  @MainActor
  func fillFirstEmptySlot(with apply: (DesignBlockID) async throws -> Void) async throws -> Bool {
    guard let page = try scene.getCurrentPage(),
          let slot = try visuallySorted(childrenTree(page)).first(where: { try isUnfilledImageSlot($0) }) else {
      return false
    }
    try await apply(slot)
    // Without a load the slot keeps showing the loading look until something else redraws it.
    try await block.forceLoadResources([slot])
    try editor.addUndoStep()
    return true
  }
}

/// The photo roll of the device, under the id of ``PhotoRollAssetSource`` so the photo library shows it as usual. A
/// photo picked from it fills the first empty slot of the page instead of being added as a loose photo; everything
/// else is the photo roll's own behavior.
final class PhotoRollSlotSource: NSObject, AssetSource {
  private let photoRoll: PhotoRollAssetSource
  private weak var engine: Engine?
  private let onNoEmptySlot: @MainActor @Sendable () -> Void

  /// - Parameter onNoEmptySlot: Invoked when a photo is picked on a page that has no empty slot.
  @MainActor
  init(engine: Engine, onNoEmptySlot: @escaping @MainActor @Sendable () -> Void) {
    photoRoll = PhotoRollAssetSource(engine: engine)
    self.engine = engine
    self.onNoEmptySlot = onNoEmptySlot
    super.init()
  }

  nonisolated var id: String {
    PhotoRollAssetSource.id
  }

  nonisolated var supportedMIMETypes: [String]? {
    photoRoll.supportedMIMETypes
  }

  // The photo library reads the access mode of the photo roll from its credits.
  nonisolated var credits: AssetCredits? {
    photoRoll.credits
  }

  nonisolated var license: AssetLicense? {
    photoRoll.license
  }

  func findAssets(queryData: AssetQueryData) async throws -> AssetQueryResult {
    try await photoRoll.findAssets(queryData: queryData)
  }

  func getGroups() async throws -> [String] {
    try await photoRoll.getGroups()
  }

  @MainActor
  func apply(asset: AssetResult) async throws -> NSNumber? {
    guard let engine else { return nil }
    // Through the engine, which calls `applyToBlock` of this source.
    let filled = try await engine.fillFirstEmptySlot { slot in
      try await engine.asset.applyToBlock(sourceID: id, assetResult: asset, block: slot)
    }
    if !filled {
      onNoEmptySlot()
    }
    // No new block was created.
    return nil
  }

  func applyToBlock(asset: AssetResult, block: DesignBlockID) async throws {
    try await photoRoll.applyToBlock(asset: asset, block: block)
  }

  func add(asset: AssetDefinition) throws {
    try photoRoll.add(asset: asset)
  }
}
