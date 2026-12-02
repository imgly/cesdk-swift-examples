import PhotosUI
import SwiftUI

/// "Create new Book": size, style and photo placement, the choices of the web photobook starter kit, as native tiles
/// that follow the system appearance. "Upload Photos" opens the system photo picker, which needs no photo library
/// permission. "Use examples" fills the book with the example photos.
struct CreateBookView: View {
  @Binding var draft: PhotobookDraft
  let onPhotosPicked: ([PhotosPickerItem]) -> Void
  let onUseExamples: () -> Void

  @State private var pickedItems: [PhotosPickerItem] = []

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 8) {
        SectionHeader("Size")
        ChoiceRow {
          ForEach(PhotobookFormat.all, id: \.self) { format in
            ChoiceTile(label: format.name, detail: format.label, isSelected: format == draft.format) {
              draft.format = format
            } preview: {
              BundleImage(name: format.thumbnail)
                .frame(width: 48, height: 48)
                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 8))
            }
          }
        }

        SectionHeader("Style")
        ChoiceRow {
          ForEach(PhotobookStyle.all, id: \.self) { style in
            ChoiceTile(label: style.name, isSelected: style == draft.style) {
              draft.style = style
            } preview: {
              BundleImage(name: style.thumbnail)
                .aspectRatio(0.8, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
          }
          // The tiles keep the width of the size tiles above.
          ForEach(0 ..< PhotobookFormat.all.count - PhotobookStyle.all.count, id: \.self) { _ in
            Color.clear.frame(maxWidth: .infinity)
          }
        }

        SectionHeader("Photo placement")
        ChoiceRow {
          ForEach(PhotoPlacement.allCases, id: \.self) { placement in
            ChoiceTile(label: placement.label, detail: placement.description,
                       isSelected: placement == draft.placement) {
              draft.placement = placement
            } preview: {
              EmptyView()
            }
          }
        }
      }
      .padding(.horizontal)
      .padding(.bottom)
    }
    .background(Color(.systemGroupedBackground))
    .navigationTitle("Create new Book")
    .navigationBarTitleDisplayMode(.inline)
    .safeAreaInset(edge: .bottom) {
      HStack(spacing: 12) {
        Button(action: onUseExamples) {
          Text("Use examples").frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        PhotosPicker(selection: $pickedItems, maxSelectionCount: photoLimit, matching: .images) {
          Text("Upload Photos").frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
      }
      .controlSize(.large)
      .padding()
      .background(.bar)
    }
    .onChange(of: pickedItems) { items in
      guard !items.isEmpty else { return }
      pickedItems = []
      onPhotosPicked(items)
    }
  }
}

/// The most photos a book takes, as in the web photobook starter kit.
private let photoLimit = 50

private struct SectionHeader: View {
  let title: String

  init(_ title: String) {
    self.title = title
  }

  var body: some View {
    Text(title)
      .font(.headline)
      .padding(.top, 16)
  }
}

private struct ChoiceRow<Content: View>: View {
  @ViewBuilder let content: Content

  var body: some View {
    // The tiles stretch to the tallest one.
    HStack(alignment: .top, spacing: 8) { content }
      .fixedSize(horizontal: false, vertical: true)
  }
}

/// A tile of a single choice group: an optional preview, a label and a detail line. The selected tile has an accent
/// border and a checkmark.
private struct ChoiceTile<Preview: View>: View {
  let label: String
  var detail: String?
  let isSelected: Bool
  let action: () -> Void
  @ViewBuilder let preview: Preview

  var body: some View {
    Button(action: action) {
      VStack(spacing: 4) {
        preview
        Text(label)
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(.primary)
          // Four sizes share a phone's width, so a long label shrinks instead of breaking into syllables.
          .lineLimit(1)
          .minimumScaleFactor(0.6)
        if let detail {
          Text(detail)
            .font(.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
      .padding(10)
      .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
      .overlay {
        RoundedRectangle(cornerRadius: 12)
          .strokeBorder(isSelected ? Color.accentColor : Color(.separator), lineWidth: isSelected ? 2 : 0.5)
      }
      .overlay(alignment: .topTrailing) {
        if isSelected {
          Image(systemName: "checkmark.circle.fill")
            .foregroundStyle(Color.accentColor)
            .padding(6)
        }
      }
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }
}

/// An image from the kit's resources.
struct BundleImage: View {
  let name: String

  var body: some View {
    if let image = UIImage(named: name, in: Bundle(for: BookPhotosSource.self), with: nil) {
      Image(uiImage: image).resizable().scaledToFit()
    } else {
      Color.clear
    }
  }
}
