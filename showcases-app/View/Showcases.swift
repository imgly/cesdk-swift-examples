import IMGLYCamera
import IMGLYEditor
import SwiftUI

struct Showcases: View {
  @State var mode = ShowcaseMode.navigationLink

  @ViewBuilder var showcases: some View {
    Section(title: "Photo Editor",
            subtitle: "Edit photo.") {
      Showcase(
        view: Editor(settings)
          .imgly.configuration { PhotoEditorConfiguration() },
        title: "Default Photo Editor",
        subtitle: "Loads empty image.",
      )
      Showcase(
        view: CustomPhotoEditor().showcaseMode(mode),
        title: "Custom Photo Editor",
        subtitle: "Custom format and photo selection.",
      ).showcaseMode(.navigationLink)
      ModalPhotoPicker(
        title: "Background Removal Photo Editor",
        subtitle: "AI-powered background removal.",
      ) { url in
        BackgroundRemovalShowcase(url: url)
      }
    }
    Section(title: "Design Editor",
            subtitle: "Built to edit various designs.") {
      Showcase(
        view: Editor(settings)
          .imgly.configuration { DesignEditorConfiguration() },
        title: "Default Design Editor",
        subtitle: "Loads empty design scene.",
      )
      Showcase(
        view: CustomDesignEditor(),
        title: "Custom Design Editor",
        subtitle: "Loads custom design scene and adds Unsplash asset source and library.",
      )
    }
    Section(title: "Video Editor",
            subtitle: "Edit video.") {
      Showcase(
        view: Editor(settings)
          .imgly.configuration { VideoEditorConfiguration() },
        title: "Default Video Editor",
        subtitle: "Loads empty video scene.",
      )
      Showcase(
        view: CustomVideoEditor(),
        title: "Custom Video Editor",
        subtitle: "Custom video scene with captions, and adds Unsplash asset source and library.",
      )
    }
    Section(title: "Camera",
            subtitle: "Capture photos and videos with the IMG.LY camera.") {
      ModalCameraShowcase(
        title: "React to Video",
        // swiftlint:disable:next line_length
        subtitle: "Loads a video into the camera that plays along while recording, then shows the result in the editor.",
        mode: .reaction(
          .vertical,
          video: URL(
            // swiftlint:disable:next line_length
            string: "https://cdn.img.ly/assets/demo/v3/ly.img.video/videos/pexels-drone-footage-of-a-surfer-barrelling-a-wave-12715991.mp4",
          )!,
        ),
      )
      ModalCameraShowcase(
        title: "Dual Camera to Video Editor",
        subtitle: "Shows the dual camera, then imports all the recorded clips into the editor.",
        mode: .dualCamera(),
      )
      ModalCameraShowcase(
        title: "Photo (Single-Take)",
        subtitle: "Captures a single photo and opens it in the photo editor.",
        mode: .standard,
        config: CameraConfiguration(
          allowModeSwitching: false,
          captureType: .photo,
          captureCount: .single,
        ),
      )
      ModalCameraShowcase(
        title: "Photo (Multi-Take)",
        subtitle: "Stacks multiple photos in the capture ring and opens them in the video editor.",
        mode: .standard,
        config: CameraConfiguration(
          allowModeSwitching: false,
          captureType: .photo,
          captureCount: .multi,
          showsPhotoPreview: false,
        ),
      )
      ModalCameraShowcase(
        title: "Video (Single-Take)",
        subtitle: "Records a single video clip (tap to start, tap to stop) and opens it in the video editor.",
        mode: .standard,
        config: CameraConfiguration(
          allowModeSwitching: false,
          captureType: .video,
          captureCount: .single,
        ),
      )
      ModalCameraShowcase(
        title: "Video (Multi-Take)",
        subtitle: "Records multiple video clips back-to-back and opens them in the video editor.",
        mode: .standard,
        config: CameraConfiguration(
          allowModeSwitching: false,
          captureType: .video,
          captureCount: .multi,
        ),
      )
      ModalCameraShowcase(
        title: "Mixed (Photo + Video)",
        subtitle: "Toggle photo/video, stack both in the ring, and open them in the video editor.",
        mode: .standard,
        config: CameraConfiguration(
          allowModeSwitching: false,
          captureType: .mixed,
          captureCount: .multi,
        ),
      )
    }
    Section(title: "Apparel Editor",
            subtitle: "Customize and export a print-ready design with a mobile apparel editor.") {
      Showcase(
        view: Editor(settings)
          .imgly.configuration { ApparelEditorConfiguration() },
        title: "Default Apparel Editor",
        subtitle: "Loads empty apparel scene.",
      )
      Showcase(
        view: CustomApparelEditor(),
        title: "Custom Apparel Editor",
        subtitle: "Loads custom apparel scene and adds Unsplash asset source and library.",
      )
    }
    Section(title: "Post- & Greeting-Card Editor",
            subtitle: "Built to facilitate optimal card design, from changing accent colors to selecting fonts.") {
      Showcase(
        view: Editor(settings)
          .imgly.configuration { PostcardEditorConfiguration() },
        title: "Default Postcard Editor",
        subtitle: "Loads empty postcard scene.",
      )
      Showcase(
        view: CustomPostcardEditor().showcaseMode(mode),
        title: "Custom Postcard Editor",
        subtitle: "Custom postcard scene selection and adds Unsplash asset source and library.",
      ).showcaseMode(.navigationLink)
    }
    Section(title: "Starter Kits") {
      Group {
        Showcase(
          view: DesignEditorStarterKit(),
          title: "Design Editor",
          subtitle: "Complete design editor inline implementation showing all setup code.",
        )
        Showcase(
          view: VideoEditorStarterKit(),
          title: "Video Editor",
          subtitle: "Complete video editor inline implementation showing all setup code.",
        )
        Showcase(
          view: PhotoEditorStarterKit(),
          title: "Photo Editor",
          subtitle: "Complete photo editor inline implementation showing all setup code.",
        )
        Showcase(
          view: ApparelEditorStarterKit(),
          title: "Apparel Editor",
          subtitle: "Complete apparel editor inline implementation showing all setup code.",
        )
        Showcase(
          view: PostcardEditorStarterKit(),
          title: "Postcard Editor",
          subtitle: "Complete postcard editor inline implementation showing all setup code.",
        )
        Showcase(
          view: PhotobookEditorStarterKit(),
          title: "Photobook Editor",
          subtitle: "Complete photobook editor inline implementation showing all setup code.",
        )
      }
    }.showcaseMode(.navigationLink)
    Section(title: "Documentation Editor Examples") {
      Group {
        Showcase(view: EditorSwiftUI(), title: "Quickstart: SwiftUI")
        Showcase(view: EditorUIKitWrapper(), title: "Quickstart: UIKit")
      }
      Group {
        Showcase(view: BasicEditorSolution(), title: "Configuration: Basics")
        Showcase(view: CallbacksEditorSolution(), title: "Configuration: Callbacks")
        Showcase(view: UiEventsEditorSolution(), title: "Configuration: UI Events")
        Showcase(view: ForceCropSolution(), title: "Configuration: Force Crop")
        Showcase(view: CropPresetsSolution(), title: "Configuration: Crop Presets")
        Showcase(view: ThemingEditorSolution(), title: "Configuration: Theming")
        Showcase(view: ColorPaletteEditorSolution(), title: "Configuration: Color Palette")
        Showcase(view: NavigationBarEditorSolution(), title: "Configuration: Navigation Bar")
        Showcase(view: NavigationBarItemEditorSolution(), title: "Configuration: Navigation Bar Item")
        Showcase(view: DockEditorSolution(), title: "Configuration: Dock")
        Showcase(view: DefaultPanelSolution(), title: "Configuration: Default Panel")
        Showcase(view: CustomPanelSolution(), title: "Configuration: Custom Panel")
        Showcase(view: DockItemEditorSolution(), title: "Configuration: Dock Item")
        Showcase(view: InspectorBarEditorSolution(), title: "Configuration: Inspector Bar")
        Showcase(view: InspectorBarItemEditorSolution(), title: "Configuration: Inspector Bar Item")
        Showcase(view: CanvasMenuEditorSolution(), title: "Configuration: Canvas Menu")
        Showcase(view: CanvasMenuItemEditorSolution(), title: "Configuration: Canvas Menu Item")
        Showcase(view: VideoTimelineEditorSolution(), title: "Configuration: Video Timeline")
        Showcase(view: EditorLayoutEditorSolution(), title: "Configuration: Editor Layout")
        Showcase(view: AddButtonEditorSolution(), title: "UI Extensions: Add a New Button")
        Showcase(view: AssetLibraryPanelSolution(), title: "UI Extensions: Asset Library")
        Showcase(
          view: NotificationsAndDialogsSolution(),
          title: "UI Extensions: Notifications and Dialogs",
        )
        Showcase(view: CustomizeBehaviourSolution(), title: "UI Extensions: Customize Behaviour")
        Showcase(view: RegisterNewComponentSolution(), title: "UI Extensions: Register a New Component")
        Showcase(view: QuickActionsEditorSolution(), title: "UI Extensions: Quick Actions")
        Showcase(view: CreateCustomPanelSolution(), title: "UI Extensions: Create a Custom Panel")
        Showcase(view: CustomLabelsEditorSolution(), title: "Customization: Custom Labels")
        Showcase(view: HideElementsEditorSolution(), title: "Customization: Hide Elements")
        Showcase(
          view: DisableOrEnableFeaturesEditorSolution(),
          title: "Customization: Disable or Enable Features",
        )
        Showcase(view: IconsEditorSolution(), title: "Customization: Icons")
        Showcase(view: PageFormatSolution(), title: "Customization: Page Format")
        Showcase(view: RearrangeButtonsEditorSolution(), title: "Customization: Rearrange Buttons")
        if #available(iOS 16.1, *) {
          Showcase(view: ChangeUIFontSolution(), title: "Appearance: Change UI Font")
        }
        Showcase(view: AssetLibraryBasicsSolution(), title: "Import Media: Asset Library Basics")
        Showcase(view: AssetLibraryEditorSolution(), title: "Import Media: Asset Library")
        Showcase(view: CustomFontsSolution(), title: "Text: Custom Fonts")
        Showcase(view: VariableFontsSolution(), title: "Text: Variable Fonts")
        Showcase(view: PhotoRollSolution(), title: "Import Media: Photo Roll")
        Showcase(view: DualCameraSolution(), title: "Import Media: Dual Camera")
        Showcase(view: UserUploadSolution(), title: "Import Media: User Upload")
        Showcase(view: RefreshAssetsSolution(), title: "Import Media: Asset Library Refresh Assets")
        Showcase(view: RecordReactionSolution(), title: "Create Video: Record Reaction")
        Showcase(view: AddCaptionsSolution(), title: "Create Video: Add Captions")
        Showcase(view: RecordVoiceoverSolution(), title: "Create Audio: Record Voiceover")
        Showcase(view: AIImageGenerationSolution(), title: "Plugin: AI Image Generation")
        Showcase(view: AutoCaptionsPluginSolution(), title: "Plugin: Auto Captions")
        Showcase(view: BackgroundRemovalPluginSolution(), title: "Plugin: Background Removal")
        Showcase(view: VoiceIsolationPluginSolution(), title: "Plugin: Voice Isolation")
        Showcase(view: CustomFeaturePluginSolution(), title: "Plugins: Custom Feature Plugin")
      }
    }.showcaseMode(.navigationLink)
    Section(title: "Documentation Camera Examples") {
      Group {
        Showcase(view: CameraSwiftUI(), title: "Quickstart: SwiftUI")
        Showcase(view: CameraUIKitWrapper(), title: "Quickstart: UIKit")
      }
      Group {
        Showcase(view: RecordingsCameraSolution(), title: "Recordings")
      }
      Group {
        Showcase(view: ConfiguredCameraSolution(), title: "Configuration")
      }
      Group {
        Showcase(view: TakePhotoCameraSolution(), title: "Take Photo")
      }
      Group {
        Showcase(view: ReactionCameraSolution(), title: "Record Reaction")
      }
    }.showcaseMode(.navigationLink)
  }

  var body: some View {
    SwiftUI.Section("Settings") {
      Picker("Presentation Mode", selection: $mode) {
        ForEach(ShowcaseMode.allCases) {
          Text(LocalizedStringKey(String(describing: $0)))
        }
      }
    }
    showcases
      .showcaseMode(mode)
  }
}

private struct EditorUIKitWrapper: UIViewControllerRepresentable {
  func makeUIViewController(context _: Context) -> EditorUIKit {
    EditorUIKit()
  }

  func updateUIViewController(_: EditorUIKit, context _: Context) {}
}

private struct CameraUIKitWrapper: UIViewControllerRepresentable {
  func makeUIViewController(context _: Context) -> CameraUIKit {
    CameraUIKit()
  }

  func updateUIViewController(_: CameraUIKit, context _: Context) {}
}
