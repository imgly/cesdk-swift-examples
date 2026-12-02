import IMGLYEditor
import IMGLYEngine

extension PhotobookEditorConfiguration {
  /// Opens the pages overview, and then follows every change of the scene: it keeps the cover, spine and back in
  /// place, sets up added pages, and checks the design again.
  static func onLoaded(context: OnLoaded.Context, store: PhotobookStore) {
    let engine = context.engine
    store.attach(engine: engine, eventHandler: context.eventHandler)
    engine.restoreSpotColors(store.spotColors)
    // The page editor shows the pages side by side, and the narrow spine would show its neighbors. A gap of two page
    // heights keeps them off the screen. The editor sets its own gap after `onCreate`, so the kit sets it here.
    if let stack = try? engine.block.find(byType: .stack).first, let page = try? engine.scene.getPages().first {
      try? engine.block.setBool(stack, property: "stack/spacingInScreenspace", value: false)
      try? engine.block.setFloat(stack, property: "stack/spacing", value: 2 * engine.block.getHeight(page))
    }
    try? engine.startHistory()
    store.openPagesOverview()
    store.isBuilt = true
    store.scheduleCheck()

    var pageCount = (try? engine.scene.getPages().count) ?? 0
    var pickerPages: [DesignBlockID] = []
    // The editor cancels its tasks when it closes.
    context.task { [weak store] in
      for await _ in engine.editor.onHistoryUpdatedWithKind {
        guard let store else { return }
        // The PDF may no longer show the book, so the next preview exports it again.
        store.bookChangedSinceExport = true
        // "Add Page" inserts a blank page, which gets its layout from the layout picker. A duplicated page brings
        // its content along. The pages overview can also move a page past the jacket.
        let moved = (try? engine.keepJacketInPlace()) == true
        let pages = (try? engine.scene.getPages()) ?? []
        let adopted = (try? engine.adoptNewPages(format: store.session.format)) ?? []
        // The repair and the set-up join the step of the change, so one undo takes back both, and an undo never
        // brings a page back without its set-up. The removal updates the history again, and that pass finds nothing
        // to do. The pages overview rebuilds its list on a history change.
        if moved || !adopted.isEmpty {
          try? engine.editor.removeUndoStep()
          try? engine.editor.addUndoStep()
        }
        // "Replace" fills a slot, but leaves it a placeholder with its "+" button.
        for slot in (try? engine.photoBlocks()) ?? [] {
          if (try? engine.block.isPlaceholderEnabled(slot)) == true,
             (try? engine.getPhotoFill(slot).uri.isEmpty) == false {
            try? engine.setPlaceholderState(slot, isPlaceholder: false)
          }
        }
        pickerPages += adopted.filter {
          pages.count > pageCount && (try? engine.block.getChildren($0).isEmpty) == true
        }
        // A repair moves the editor's current page, which closes the sheet, so the picker waits for the next pass.
        if !moved {
          for page in pickerPages where engine.block.isValid(page) {
            store.openLayoutPicker(for: page, isNewPage: true)
          }
          pickerPages = []
        }
        pageCount = pages.count
        store.scheduleCheck()
      }
    }
  }
}
