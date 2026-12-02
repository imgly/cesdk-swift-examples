import Foundation

// highlight-starter-kit-photobook-content
/// The designed content of the kit: the scene each size and style starts from, the page layouts, and the photos
/// behind "Use examples". Implement it to serve the content from your own server or the app bundle.
protocol PhotobookContent: Sendable {
  /// The scene archive (`.imgly`) that a book of `format` and `style` starts from. The scene has a cover page, inner
  /// pages, a spine and a back page, whose kinds are `photobook/cover`, `photobook/spine` and `photobook/back`.
  func styleScene(format: PhotobookFormat, style: PhotobookStyle) -> URL

  /// The asset source JSON (`content.json`) of the layouts for `format`. Each asset's `meta.uri` points to a
  /// `.blocks` file with one page, and `meta.thumbUri` to its preview image.
  func layouts(format: PhotobookFormat) -> URL

  /// The value that replaces `{{base_url}}` in the JSON of ``layouts(format:)``.
  var layoutsBaseURL: URL { get }

  /// The photos behind "Use examples".
  func examplePhotos() -> [PhotobookPhoto]
}

// highlight-starter-kit-photobook-content

/// The content of the web photobook starter kit on the IMG.LY CDN. The photos, scenes and layouts are demo content:
/// replace them with your own before production.
struct ImglyPhotobookContent: PhotobookContent {
  // The A4 Landscape scenes and layouts were added in the 1.86.0 folder; its other files equal those of 1.85.0.
  private let baseURL = URL(
    string: "https://staticimgly.com/imgly/cesdk-web-examples-data/1.86.0/starterkit-photobook-editor/assets",
  )!

  func styleScene(format: PhotobookFormat, style: PhotobookStyle) -> URL {
    baseURL.appendingPathComponent("style-\(style.id)-\(format.id).imgly")
  }

  func layouts(format: PhotobookFormat) -> URL {
    baseURL.appendingPathComponent("layouts/\(format.id)/content.json")
  }

  var layoutsBaseURL: URL {
    baseURL.appendingPathComponent("layouts")
  }

  func examplePhotos() -> [PhotobookPhoto] {
    (1 ... 50).map { number in
      let landscape = Self.landscapeNumbers.contains(number)
      return PhotobookPhoto(
        url: baseURL.appendingPathComponent("photos/chic\(number).jpg"),
        width: landscape ? 1024 : 765,
        height: landscape ? 572 : 1024,
      )
    }
  }

  /// The example photos in landscape; every other one is portrait.
  private static let landscapeNumbers: Set = [24, 25, 26, 27, 28, 29, 31, 38, 39, 42, 43, 44, 45, 46, 47]
}
