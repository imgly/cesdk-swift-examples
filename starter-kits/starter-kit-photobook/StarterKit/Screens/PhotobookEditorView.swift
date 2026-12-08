import IMGLYEditor
import SwiftUI

/// Hosts the editor for one book, with the kit's book preview and the leave dialog. While the editor builds the
/// pages of a new book, the "Creating" screen stays on top.
struct PhotobookEditorView: View {
  @StateObject private var store: PhotobookStore
  private let onExit: () -> Void

  // Provide `EngineSettings` with your license and an optional userId.
  // highlight-starter-kit-engine-settings
  private let settings = EngineSettings(
    license: secrets.licenseKey, // Use nil for evaluation mode with watermark
    userID: "<your unique user id>",
  )
  // highlight-starter-kit-engine-settings

  init(session: PhotobookSession, content: PhotobookContent, onExit: @escaping () -> Void) {
    _store = StateObject(wrappedValue: PhotobookStore(session: session, content: content))
    self.onExit = onExit
  }

  var body: some View {
    ZStack {
      Editor(settings)
        .imgly.configuration { PhotobookEditorConfiguration(store: store) }
      if !store.isBuilt {
        CreatingView(style: store.session.style, progress: nil)
          .ignoresSafeArea()
      }
    }
    .toolbar(store.isBuilt ? .automatic : .hidden, for: .navigationBar)
    .fullScreenCover(isPresented: $store.showPreview) {
      BookPreviewView(store: store)
    }
    .alert("Leave this book?", isPresented: $store.showLeaveAlert) {
      Button("Leave", role: .destructive) {
        store.detach()
        onExit()
      }
      Button("Stay", role: .cancel) {}
    } message: {
      Text("The book is not saved. Export it as PDF to keep it.")
    }
    .alert("The book could not be created", isPresented: $store.showLoadError) {
      Button("OK") {
        store.detach()
        onExit()
      }
    } message: {
      Text("Check the network connection and try again.")
    }
    .alert("This page has no empty photo slot", isPresented: $store.showNoEmptySlot) {
      Button("OK", role: .cancel) {}
    } message: {
      Text("Select a photo to replace it.")
    }
  }
}
