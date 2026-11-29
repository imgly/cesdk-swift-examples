import IMGLYEditor
import IMGLYEngine
import SwiftUI

/// "Select Layout": the layouts grouped by their number of photos. A tap applies a layout and keeps the sheet open,
/// so several layouts can be tried; each one is a separate undo step.
struct LayoutPickerView: View {
  @ObservedObject var store: PhotobookStore
  let page: DesignBlockID
  /// Whether "Add Page" just created ``page``. Closing the sheet without a layout removes such a page again.
  let isNewPage: Bool

  @State private var groups: [(group: String, layouts: [PageLayout])]?
  @State private var selected: PageLayout?
  @State private var applied: PageLayout?
  @State private var showError = false
  @State private var showLoadError = false
  /// Changes on "Try Again", which loads the layouts again.
  @State private var loadAttempt = 0

  var body: some View {
    NavigationView {
      List {
        if let groups {
          ForEach(groups, id: \.group) { group in
            SwiftUI.Section(group.group.replacingOccurrences(of: "Image", with: "Photo")) {
              ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 12) {
                  ForEach(group.layouts) { layout in
                    thumbnail(layout)
                  }
                }
                .padding(.vertical, 4)
              }
              .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
            }
          }
        } else {
          ProgressView().frame(maxWidth: .infinity)
        }
      }
      .navigationTitle("Select Layout")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button {
            store.eventHandler?.send(.closeSheet)
          } label: {
            Image(systemName: "xmark")
          }
          .accessibilityLabel("Close")
        }
      }
    }
    .task(id: loadAttempt) {
      // The engine is gone only while the editor closes, and the sheet closes with it.
      guard let engine = store.engine else { return }
      do {
        // "Try Again" downloads the layouts again, because the editor loads them only once.
        if loadAttempt > 0 {
          try await engine.loadLayouts(content: store.content, format: store.session.format)
        }
        groups = try await engine.findLayouts()
      } catch is CancellationError {
        // The sheet closed while the layouts loaded.
      } catch {
        showLoadError = true
      }
    }
    .alert("The layout could not be loaded", isPresented: $showError) {
      Button("OK") {}
    }
    .alert("The layouts could not be loaded", isPresented: $showLoadError) {
      Button("Try Again") { loadAttempt += 1 }
      Button("Close", role: .cancel) { store.eventHandler?.send(.closeSheet) }
    }
    .onDisappear(perform: close)
  }

  private func thumbnail(_ layout: PageLayout) -> some View {
    Button {
      selected = layout
      Task {
        do {
          try await store.applyLayout(layout, to: page)
          applied = layout
        } catch {
          showError = true
          if selected == layout {
            selected = applied
          }
        }
      }
    } label: {
      AsyncImage(url: layout.thumbnail) { image in
        image.resizable().scaledToFit()
      } placeholder: {
        ProgressView()
      }
      .padding(4)
      .frame(width: 96, height: 96)
      .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 6))
      .overlay {
        if layout == selected {
          RoundedRectangle(cornerRadius: 6).strokeBorder(Color.accentColor, lineWidth: 2)
        }
      }
    }
    .buttonStyle(.plain)
  }

  /// Waits for the layouts still being applied. A page from "Add Page" that is still blank got no layout, and
  /// nobody asked for it.
  private func close() {
    guard isNewPage else { return }
    Task { [store, page] in
      await store.waitForLayouts()
      guard let engine = store.engine, engine.block.isValid(page),
            (try? engine.block.getChildren(page).isEmpty) == true else { return }
      try? engine.block.destroy(page)
      try? engine.editor.addUndoStep()
    }
  }
}
