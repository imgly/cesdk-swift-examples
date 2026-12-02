import Foundation
import IMGLYEditor
import IMGLYEngine

extension PhotobookEditorConfiguration {
  /// Loads the asset sources and the layouts, then loads the style scene of the book and fills it with the picked
  /// photos.
  static func onCreate(engine: Engine, store: PhotobookStore) async throws {
    let session = store.session
    try await OnCreate.applyBaseSettings(engine)
    // Keeps the editor's set-up from stacking all pages on top of each other. The engine turns the carousel off later,
    // because the spine is narrower than the pages.
    try engine.editor.setSettingBool("features/pageCarouselEnabled", value: true)
    // Press and hold a photo, then drag it onto another photo to swap the two.
    try engine.editor.setSettingBool("dragToSwapFills/enabled", value: true)

    try await loadAssetSources(engine: engine, store: store)

    // highlight-starter-kit-on-create-scene
    try await engine.scene.loadArchive(from: store.content.styleScene(format: session.format, style: session.style))
    try engine.prepareStyleScene(format: session.format)
    // The page editor shows the pages side by side, so no other page lies on top of the current one.
    if let stack = try engine.block.find(byType: .stack).first {
      try engine.block.setEnum(stack, property: "stack/axis", value: "Horizontal")
    }
    if session.placement == .autoFill {
      try engine.autoFillPhotos(session.photos)
      if session.useExamples {
        try engine.autoFillCaptions(session.style.exampleCaptions)
      }
    }
    // highlight-starter-kit-on-create-scene
    store.spotColors = engine.replaceSpotColors()
    // Start the history here, so undo cannot take the book apart.
    try engine.startHistory()
  }

  private static func loadAssetSources(engine: Engine, store: PhotobookStore) async throws {
    let basePath = try engine.editor.getSettingString("basePath")
    guard let baseURL = URL(string: basePath) else { return }
    // highlight-starter-kit-on-load-asset-sources
    let sourceIDs = ["ly.img.filter", "ly.img.effect", "ly.img.blur", "ly.img.typeface", "ly.img.crop.presets"]
    try await withThrowingTaskGroup(of: Void.self) { group in
      for id in sourceIDs {
        group.addTask {
          _ = try await engine.asset.addLocalAssetSourceFromJSON(
            baseURL.appendingPathComponent(id).appendingPathComponent("content.json"),
          )
        }
      }
      group.addTask {
        try await engine.loadLayouts(content: store.content, format: store.session.format)
      }
      try await group.waitForAll()
    }

    try engine.asset.addLocalSource(
      sourceID: "ly.img.image.upload",
      supportedMimeTypes: ["image/jpeg", "image/png", "image/svg+xml", "image/gif", "image/apng", "image/bmp"],
    )
    // highlight-starter-kit-on-load-asset-sources
    let onNoEmptySlot: @MainActor @Sendable () -> Void = { [weak store] in store?.showNoEmptySlot = true }
    try engine.asset.addSource(BookPhotosSource(
      engine: engine,
      photos: store.session.photos,
      onNoEmptySlot: onNoEmptySlot,
    ))
    // The photo roll: the device library, through the system photo picker.
    try engine.asset.addSource(PhotoRollSlotSource(engine: engine, onNoEmptySlot: onNoEmptySlot))
  }
}
