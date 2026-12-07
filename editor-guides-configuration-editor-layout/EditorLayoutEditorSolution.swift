import IMGLYEditor
import IMGLYEngine
import SwiftUI

/// Editor demonstrating the side-by-side layout, which shows the timeline and the dock in a column beside the
/// canvas on a large editor.
///
/// `editor` and `subclassEditor` set the layout once. They are not mounted; they exist so that every snippet the
/// guide renders is compiled. The showcase runs `LayoutSwitchingEditor`, which starts side by side and switches the
/// layout while the editor is open.
struct EditorLayoutEditorSolution: View {
  let settings = EngineSettings(license: secrets.licenseKey, // pass nil for evaluation mode with watermark
                                userID: "<your unique user id>")

  var editor: some View {
    Editor(settings)
      .imgly.configuration {
        GuideEditorConfiguration { builder in
          // highlight-editorLayout-builder
          builder.layout(.sideBySide)
          // highlight-editorLayout-builder
          addEditorLayoutVideoPanels(to: builder)
        }
        EditorLayoutDemoSceneConfiguration()
      }
  }

  var subclassEditor: some View {
    Editor(settings)
      .imgly.configuration {
        // highlight-editorLayout-subclassCompose
        GuideEditorConfiguration { builder in
          addEditorLayoutVideoPanels(to: builder)
        }
        SideBySideEditorConfiguration()
        // highlight-editorLayout-subclassCompose
        EditorLayoutDemoSceneConfiguration()
      }
  }

  @State private var isPresented = false

  var body: some View {
    Button("Use the Editor") {
      isPresented = true
    }
    .fullScreenCover(isPresented: $isPresented) {
      ModalEditor {
        LayoutSwitchingEditor(settings: settings)
      }
    }
  }
}

// highlight-editorLayout-subclass
final class SideBySideEditorConfiguration: EditorConfiguration {
  override var layout: EditorLayout? {
    .sideBySide
  }
}

// highlight-editorLayout-subclass

/// The `@State` lives in the view whose `body` holds the configuration, so a change runs the configuration again.
private struct LayoutSwitchingEditor: View {
  let settings: EngineSettings

  // highlight-editorLayout-state
  @State private var layout: EditorLayout = .sideBySide
  // highlight-editorLayout-state

  var body: some View {
    Editor(settings)
      .imgly.configuration {
        GuideEditorConfiguration { builder in
          // highlight-editorLayout-liveSwitch
          builder.layout(layout)
          builder.navigationBar { navigationBar in
            navigationBar.modify { _, items in
              items.addLast(placement: .topBarTrailing) {
                NavigationBar.Button(id: "my.package.navigationBar.button.switchLayout") { _ in
                  layout = layout == .sideBySide ? .stacked : .sideBySide
                } label: { context in
                  // highlight-editorLayout-readBack
                  Label("Switch Layout", systemImage: "rectangle.split.2x1")
                    .accessibilityValue(context.state.layout == .sideBySide ? "Side by side" : "Stacked")
                  // highlight-editorLayout-readBack
                }
              }
            }
          }
          // highlight-editorLayout-liveSwitch
          addEditorLayoutVideoPanels(to: builder)
        }
        EditorLayoutDemoSceneConfiguration()
      }
  }
}

// highlight-editorLayout-bottomPanel
/// Adds what the side-by-side column holds: the timeline as the bottom panel and the dock.
@MainActor
func addEditorLayoutVideoPanels(to builder: EditorConfiguration.Builder) {
  builder.bottomPanel { bottomPanel in
    // Built once here rather than inside `content`, which re-renders with the editor.
    let timeline = Timeline.Configuration { configuration in
      configuration.header { _ in
        Timeline.ItemGroup(placement: .leading) {
          Timeline.Labels.timecode()
        }
        Timeline.ItemGroup(placement: .center) {
          Timeline.Buttons.playPause()
        }
        Timeline.ItemGroup(placement: .trailing) {
          Timeline.Buttons.toggleExpanded()
        }
      }
      configuration.addClip = Timeline.Buttons.addClip()
      configuration.addAudio = Timeline.Buttons.addAudio()
    }
    bottomPanel.content { context in
      Timeline(context: context, configuration: timeline)
    }
  }
  builder.dock { dock in
    dock.items { _ in
      Dock.Buttons.photoRoll()
      Dock.Buttons.overlaysLibrary()
      Dock.Buttons.textLibrary()
      Dock.Buttons.stickersAndShapesLibrary()
      Dock.Buttons.audioLibrary()
    }
  }
}

// highlight-editorLayout-bottomPanel

/// Demo scaffolding, not part of the lesson: a video template with several clips, text and audio, so the timeline
/// has tracks to show, and the asset library content that the dock and the timeline buttons open.
private final class EditorLayoutDemoSceneConfiguration: EditorConfiguration {
  // The asset library leaves out its video and audio categories by default, so the Audio sheet would be empty.
  override var assetLibrary: AssetLibraryConfiguration? {
    AssetLibraryConfiguration { builder in
      builder.includeAVResources = true
    }
  }

  override var onCreate: OnCreate.Handler? {
    { engine, _ in
      let basePath = try engine.editor.getSettingString("basePath")
      guard let baseURL = URL(string: basePath) else { return }
      try await engine.scene.load(
        from: baseURL.appendingPathComponent("ly.img.templates/templates/milli-surf-school.scene"),
      )
      // The template opens on a blurred intro, so start where its clips show.
      if let page = try engine.scene.getCurrentPage() {
        try engine.block.setPlaybackTime(page, time: 7)
      }
      // The template turns off every scope of its blocks, so a user could not select or edit a clip.
      let scopes = engine.editor.findAllScopes()
      for block in engine.block.findAll() {
        for scope in scopes {
          try engine.block.setScopeEnabled(block, key: scope, enabled: true)
        }
      }
      let sourceIDs = [
        "ly.img.image", "ly.img.video", "ly.img.audio", "ly.img.sticker", "ly.img.vector.shape",
        "ly.img.typeface", "ly.img.text", "ly.img.text.styles", "ly.img.text.curves", "ly.img.text.components",
      ]
      for sourceID in sourceIDs {
        _ = try await engine.asset.addLocalAssetSourceFromJSON(
          baseURL.appendingPathComponent(sourceID).appendingPathComponent("content.json"),
        )
      }
      // Photo Roll and Add Clip upload into the image and video sources.
      let uploadSources: [(id: String, mimeTypes: [String])] = [
        ("ly.img.image.upload", ["image/jpeg", "image/png", "image/svg+xml", "image/gif", "image/apng", "image/bmp"]),
        ("ly.img.audio.upload", ["audio/mpeg", "audio/mp4", "audio/wav", "audio/x-wav", "audio/ogg", "audio/aac"]),
        ("ly.img.video.upload", ["video/mp4", "video/quicktime"]),
      ]
      for source in uploadSources {
        try engine.asset.addLocalSource(sourceID: source.id, supportedMimeTypes: source.mimeTypes)
      }
      try engine.asset.addSource(PhotoRollAssetSource(engine: engine))
    }
  }
}

#Preview {
  EditorLayoutEditorSolution()
}
