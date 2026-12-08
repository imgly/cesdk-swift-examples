import IMGLYEditor
import IMGLYEngine
import SwiftUI

// MARK: - Navigation Bar

extension PhotobookEditorConfiguration {
  /// Back, undo, redo, check and export. Back leaves the page editor for the pages overview, and the pages overview
  /// for "Create new Book". Check opens the design check with its number of issues. Export opens the book preview,
  /// which exports the print PDF.
  static func navigationBar(store: PhotobookStore) -> NavigationBar.Configuration {
    NavigationBar.Configuration { builder in
      builder.items { _ in
        NavigationBar.ItemGroup(placement: .topBarLeading) {
          NavigationBar.Button(id: "ly.img.photobook.navigationBar.back") { context in
            store.back(from: context.state.viewMode)
          } label: { context in
            NavigationLabel(context.state.viewMode == .pages ? "Close" : "Pages", direction: .backward)
          }
        }
        NavigationBar.ItemGroup(placement: .topBarTrailing) {
          NavigationBar.Buttons.undo()
          NavigationBar.Buttons.redo()
          NavigationBar.Button(id: "ly.img.photobook.navigationBar.check") { _ in
            store.openChecks()
          } label: { _ in
            CheckLabel(store: store)
          } isEnabled: { !$0.state.isCreating }
          NavigationBar.Button(id: "ly.img.photobook.navigationBar.export") { context in
            context.eventHandler.send(.closeSheet)
            store.showPreview = true
          } label: { _ in
            Label("Export", systemImage: "square.and.arrow.up")
          } isEnabled: { !$0.state.isCreating }
        }
      }
    }
  }
}

/// "Check", or a warning with the number of issues of the last design check. The navigation bar has no room for
/// "2 Issues" next to the other buttons, so it moves them into a "More" menu; the count alone fits.
private struct CheckLabel: View {
  @ObservedObject var store: PhotobookStore

  var body: some View {
    let count = store.findings?.count ?? 0
    if count == 0 {
      Label("Check", systemImage: "checkmark.circle")
    } else {
      HStack(spacing: 4) {
        Image(systemName: "exclamationmark.triangle")
        Text("\(count)").monospacedDigit()
      }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(count == 1 ? "1 Issue" : "\(count) Issues")
    }
  }
}

// MARK: - Dock

extension PhotobookEditorConfiguration {
  /// The dock of the page editor: "Pages", "Layout" and "Photos". Tapping a photo of the book fills the first empty
  /// slot of the page.
  static func dock(store: PhotobookStore) -> Dock.Configuration {
    Dock.Configuration { builder in
      builder.items { _ in
        Dock.Button(id: "ly.img.photobook.dock.pages") { _ in
          store.openPagesOverview()
        } label: { _ in
          Label("Pages", systemImage: "square.grid.2x2")
        }
        Dock.Button(id: "ly.img.photobook.dock.layout") { context in
          if let page = try context.engine.scene.getCurrentPage() {
            store.openLayoutPicker(for: page, isNewPage: false)
          }
        } label: { _ in
          Label("Layout", systemImage: "rectangle.split.2x2")
        } isEnabled: { context in
          // The cover, the spine and the back keep the design of the style.
          guard let page = try context.engine.scene.getCurrentPage() else { return false }
          return try !context.engine.isJacketPage(page)
        }
        Dock.Buttons.imagesLibrary(title: { _ in Text("Photos") })
      }
    }
  }
}

// MARK: - Inspector Bar

extension PhotobookEditorConfiguration {
  /// The bar for the selected block: "Change Layout" for the page, "Edit" and "Format" for text, and "Replace",
  /// "Adjust", "Filter" and "Crop" for a photo. The style scene's permissions hide what a block does not allow.
  static func inspectorBar(store: PhotobookStore) -> InspectorBar.Configuration {
    InspectorBar.Configuration { builder in
      builder.items { _ in
        InspectorBar.Button(id: "ly.img.photobook.inspectorBar.changeLayout") { context in
          store.openLayoutPicker(for: context.selection.block, isNewPage: false)
        } label: { _ in
          Label("Change Layout", systemImage: "rectangle.split.2x2")
        } isVisible: { context in
          // The cover, the spine and the back keep the design of the style.
          try context.selection.type == .page && !context.engine.isJacketPage(context.selection.block)
        }
        InspectorBar.Buttons.replace() // Photo
        InspectorBar.Buttons.editText() // Text
        InspectorBar.Buttons.formatText() // Text
        InspectorBar.Buttons.adjustments() // Photo
        InspectorBar.Buttons.filter() // Photo
        InspectorBar.Buttons.crop() // Photo
        InspectorBar.Buttons.duplicate() // Photo, text
        InspectorBar.Buttons.delete() // Photo, text
      }
    }
  }
}

// MARK: - Canvas Menu

extension PhotobookEditorConfiguration {
  /// The menu next to the selected block.
  static var canvasMenu: CanvasMenu.Configuration {
    CanvasMenu.Configuration { builder in
      builder.items { _ in
        CanvasMenu.Buttons.bringForward()
        CanvasMenu.Buttons.sendBackward()
        CanvasMenu.Divider()
        CanvasMenu.Buttons.duplicate()
        CanvasMenu.Buttons.delete()
      }
    }
  }
}

// MARK: - Asset Library

extension PhotobookEditorConfiguration {
  /// The photo library of "Replace" and of the dock's "Photos" button: the photos of the book first, then the photo
  /// roll of the device.
  static var assetLibrary: AssetLibraryConfiguration {
    AssetLibraryConfiguration { builder in
      builder.modify { categories in
        categories.replace(id: AssetLibraryCategory.ID.images, AssetLibraryCategory(
          id: AssetLibraryCategory.ID.images,
          title: "Photos",
          icon: Image(systemName: "photo"),
          sections: [
            .image(id: BookPhotosSource.id, title: "Book Photos", source: .init(id: BookPhotosSource.id)),
            .photoRoll(id: "ly.img.photobook.section.photoRoll", title: "Photo Roll", media: [.image]),
          ],
        ))
      }
    }
  }
}
