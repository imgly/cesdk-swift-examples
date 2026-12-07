import IMGLYEditor
import SwiftUI

// MARK: - Layout Preference

/// The editor layout that an app user picks in the layout menu. It is stored in `UserDefaults`, so the choice
/// survives a relaunch.
enum VideoEditorLayoutPreference: String, CaseIterable, Identifiable {
  case stacked
  case sideBySide

  /// The `UserDefaults` key of the preference.
  static let storageKey = "ly.img.starterkit.video.layout"

  var id: Self {
    self
  }

  var layout: EditorLayout {
    switch self {
    case .stacked: .stacked
    case .sideBySide: .sideBySide
    }
  }

  var title: LocalizedStringResource {
    switch self {
    case .stacked: .imgly.localized("ly_img_editor_navigation_bar_layout_option_stacked")
    case .sideBySide: .imgly.localized("ly_img_editor_navigation_bar_layout_option_side_by_side")
    }
  }
}

// MARK: - Layout Menu

/// A navigation bar menu that lets an app user switch the editor layout while the editor is open. Where side by side
/// does not apply, such as on a phone or an iPad in portrait, the editor stays stacked and shows the choice after the
/// next rotation. A pick of side by side then shows a short notice.
struct VideoEditorLayoutMenu: NavigationBar.Item {
  var id: EditorComponentID {
    "ly.img.starterkit.video.layoutMenu"
  }

  func body(_ context: NavigationBar.Context) throws -> some View {
    LayoutMenu(shownLayout: context.state.layout)
  }
}

private struct LayoutMenu: View {
  /// The layout that the editor shows now. It stays stacked where side by side does not apply.
  let shownLayout: EditorLayout

  @AppStorage(VideoEditorLayoutPreference.storageKey) private var preference = VideoEditorLayoutPreference.sideBySide
  /// Whether the app user picked side by side within the last `noticeDuration`.
  @State private var hasPickedSideBySide = false
  /// How long the notice stays after a pick.
  private let noticeDuration: Duration = .seconds(3)

  var body: some View {
    Menu {
      // A tap on the checked row changes no value, so the setter sets the flag and not `onChange(of:)`.
      Picker(selection: Binding {
        preference
      } set: { pick in
        preference = pick
        hasPickedSideBySide = pick == .sideBySide
      }) {
        ForEach(VideoEditorLayoutPreference.allCases) { preference in
          Text(preference.title).tag(preference)
        }
      } label: {
        Text(.imgly.localized("ly_img_editor_navigation_bar_button_layout"))
      }
    } label: {
      Label {
        Text(.imgly.localized("ly_img_editor_navigation_bar_button_layout"))
      } icon: {
        Image(systemName: "rectangle.split.2x1")
      }
      .labelStyle(.iconOnly)
    }
    .task(id: hasPickedSideBySide) {
      try? await Task.sleep(for: noticeDuration)
      if !Task.isCancelled {
        hasPickedSideBySide = false
      }
    }
    // The editor applies a pick in a later render pass, so the notice reads the shown layout in each pass and not
    // once at the pick.
    .popover(isPresented: Binding {
      hasPickedSideBySide && shownLayout == .stacked
    } set: {
      hasPickedSideBySide = $0
    }) {
      LayoutNotice()
    }
  }
}

private struct LayoutNotice: View {
  /// In points.
  private let width: CGFloat = 260

  var body: some View {
    let notice = Text(.imgly.localized("ly_img_editor_navigation_bar_layout_notice_needs_wider_screen"))
      .font(.footnote)
      .padding()
      .frame(width: width)
    // Before iOS 16.4 a popover on an iPhone is a sheet.
    if #available(iOS 16.4, *) {
      notice.presentationCompactAdaptation(.popover)
    } else {
      notice.presentationDetents([.medium])
    }
  }
}
