import IMGLYEditor
import IMGLYEngine
import SwiftUI

// CE.SDK Starter Kit: Photobook Editor
//
// The editor of one photobook: the pages overview, the page editor, the layout picker and the design check. The
// book preview and the PDF export are the kit's own screens in `PhotobookEditorView`.

/// The editor configuration of one photobook.
final class PhotobookEditorConfiguration: EditorConfiguration {
  let store: PhotobookStore

  init(store: PhotobookStore) {
    self.store = store
    super.init()
  }

  override var zoomPadding: CGFloat? {
    16
  }

  // MARK: - Callbacks

  override var onCreate: OnCreate.Handler? {
    { [store] engine, _ in try await Self.onCreate(engine: engine, store: store) }
  }

  override var onLoaded: OnLoaded.Handler? {
    { [store] context, _ in Self.onLoaded(context: context, store: store) }
  }

  override var onChanged: OnChanged.Handler? {
    { [store] update, context, existing in
      try existing()
      if case let .page(_, index) = update {
        store.pageIndex = index
      }
      guard case let .viewMode(_, state) = update else { return }
      store.pageIndex = state.pageIndex
      // Selecting a page in the pages overview hides the other pages, which then lose their thumbnails.
      if state.editorViewMode == .pages {
        try context.engine.showAllPages()
      }
    }
  }

  override var onError: OnError.Handler? {
    { [store] _, _, existing in
      // The editor's error alert closes the editor, which does nothing when the editor is the first screen of
      // the navigation stack. A book that could not be built goes back to "Create new Book" instead.
      if store.isBuilt {
        existing()
      } else {
        store.showLoadError = true
      }
    }
  }

  override var onClose: OnClose.Handler? {
    { [store] _, _, _ in store.showLeaveAlert = true }
  }

  // MARK: - UI Components

  override var navigationBar: NavigationBar.Configuration? {
    Self.navigationBar(store: store)
  }

  override var dock: Dock.Configuration? {
    Self.dock(store: store)
  }

  override var inspectorBar: InspectorBar.Configuration? {
    Self.inspectorBar(store: store)
  }

  override var canvasMenu: CanvasMenu.Configuration? {
    Self.canvasMenu
  }

  override var assetLibrary: AssetLibraryConfiguration? {
    Self.assetLibrary
  }
}
