import IMGLYEditor
import PhotosUI
import SwiftUI

// MARK: - Starter Kit View

/// The complete photobook experience: "Create new Book", the editor with its pages overview, the book preview and
/// the PDF export. Books are not saved; the exported PDF is the result.
///
/// Place it in a `NavigationStack`: the editor puts its buttons in the navigation bar.
struct PhotobookEditorStarterKit: View {
  /// Where the style scenes, the layouts and the example photos load from.
  var content: PhotobookContent = ImglyPhotobookContent()

  private enum Screen {
    case createBook
    /// The picked photos are read; the progress goes from 0 to 1.
    case creating(progress: Double)
    case editor(PhotobookSession, id: UUID)
  }

  @State private var screen = Screen.createBook
  @State private var draft = PhotobookDraft()
  /// The message about photos that could not be imported, for example iCloud photos without network.
  @State private var importFailure: String?

  var body: some View {
    screenView
      .alert(
        importFailure ?? "",
        isPresented: Binding(get: { importFailure != nil }, set: {
          if !$0 {
            importFailure = nil
          }
        }),
      ) {
        Button("OK") {}
      }
  }

  @ViewBuilder private var screenView: some View {
    switch screen {
    case .createBook:
      CreateBookView(draft: $draft, onPhotosPicked: createBook, onUseExamples: createExampleBook)
    case let .creating(progress):
      CreatingView(style: draft.style, progress: progress)
        .toolbar(.hidden, for: .navigationBar)
    case let .editor(session, id):
      PhotobookEditorView(session: session, content: content) {
        PhotoImport.removePhotos()
        draft = PhotobookDraft()
        screen = .createBook
      }
      .id(id)
    }
  }

  /// Reads the picked photos, then opens the editor that fills the pages with the photos in selection order.
  private func createBook(_ items: [PhotosPickerItem]) {
    guard !items.isEmpty else { return }
    let draft = draft
    screen = .creating(progress: 0)
    Task {
      let photos = await PhotoImport.load(items) { screen = .creating(progress: $0) }
      let failed = items.count - photos.count
      if failed > 0 {
        importFailure = photos.isEmpty
          ? "None of the \(items.count) photos could be imported."
          : "\(failed) of \(items.count) photos could not be imported."
      }
      guard !photos.isEmpty else {
        screen = .createBook
        return
      }
      openEditor(photos: photos, draft: draft, useExamples: false)
    }
  }

  /// Opens the editor with the example photos and the example captions of the style.
  private func createExampleBook() {
    openEditor(photos: content.examplePhotos(), draft: draft, useExamples: true)
  }

  private func openEditor(photos: [PhotobookPhoto], draft: PhotobookDraft, useExamples: Bool) {
    let session = PhotobookSession(
      format: draft.format,
      style: draft.style,
      photos: photos,
      placement: draft.placement,
      useExamples: useExamples,
    )
    screen = .editor(session, id: UUID())
  }
}

// MARK: - Preview

#Preview {
  NavigationStack {
    PhotobookEditorStarterKit()
  }
}
