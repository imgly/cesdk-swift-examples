import CoreGraphics
import IMGLYEngine
import UIKit

/// Where a page sits in the bound book.
enum PhotobookPageRole {
  case cover
  case spine
  case back
  case inside
}

/// A page of the book as the preview lays it out.
struct PreviewPage: Hashable {
  /// The index of the page in the scene, which is also its page in the PDF.
  let index: Int
  let role: PhotobookPageRole
  /// The trim size of the page in PDF points.
  let size: CGSize

  /// The page width divided by the page height.
  var aspectRatio: CGFloat {
    size.width / size.height
  }
}

extension Engine {
  /// The pages of the scene, with their trim sizes in PDF points.
  func previewPages() throws -> [PreviewPage] {
    guard let scene = try scene.get() else { return [] }
    let pointsPerUnit: Float = switch try self.scene.getDesignUnit() {
    case .mm: 72 / 25.4
    case .in: 72
    default: try 72 / block.getFloat(scene, property: "scene/dpi")
    }
    return try self.scene.getPages().enumerated().map { index, page in
      let role: PhotobookPageRole = switch try block.getKind(page) {
      case PhotobookPageKind.cover: .cover
      case PhotobookPageKind.spine: .spine
      case PhotobookPageKind.back: .back
      default: .inside
      }
      return try PreviewPage(
        index: index,
        role: role,
        size: CGSize(
          width: CGFloat(block.getWidth(page) * pointsPerUnit),
          height: CGFloat(block.getHeight(page) * pointsPerUnit),
        ),
      )
    }
  }
}

/// Renders the pages of the print PDF at `url`, which `exportBookPDF(originals:onProgress:)` wrote. Each PDF page
/// has the bleed and the crop marks around the page, an equal margin on each side, so a render shows only the
/// trimmed page.
///
/// Renders run one at a time and off the main thread, and the results stay in a small cache.
@MainActor
final class PageRenderer {
  /// The PDF that the preview shows and shares.
  let url: URL
  /// The pages in scene order.
  let pages: [PreviewPage]
  private let cache = NSCache<NSNumber, UIImage>()
  private var queue: Task<Void, Never>?

  init(url: URL, pages: [PreviewPage]) {
    self.url = url
    self.pages = pages
    cache.totalCostLimit = 64 * 1024 * 1024
  }

  /// Renders the page at `index` about `width` pixels wide, or returns nil when the page cannot be rendered or the
  /// caller was cancelled.
  func render(index: Int, width: CGFloat) async -> UIImage? {
    let previous = queue
    let task = Task { @MainActor () -> UIImage? in
      await previous?.value
      // A page that left the screen or a closed preview while it waited is not rendered.
      guard !Task.isCancelled else { return nil }
      return await renderNow(index: index, width: width)
    }
    queue = Task { _ = await task.value }
    // The queued task does not inherit the caller's cancellation, so it is passed on.
    return await withTaskCancellationHandler {
      await task.value
    } onCancel: {
      task.cancel()
    }
  }

  private func renderNow(index: Int, width: CGFloat) async -> UIImage? {
    if let cached = cache.object(forKey: NSNumber(value: index)), cached.size.width * cached.scale >= width {
      return cached
    }
    guard pages.indices.contains(index),
          let image = await Self.renderPDFPage(url: url, index: index, trimSize: pages[index].size, width: width)
    else { return nil }
    let page = UIImage(cgImage: image)
    cache.setObject(page, forKey: NSNumber(value: index), cost: image.bytesPerRow * image.height)
    return page
  }

  /// The function is not isolated to the main actor, so the photos of the PDF decode off the main thread.
  private nonisolated static func renderPDFPage(url: URL, index: Int, trimSize: CGSize,
                                                width: CGFloat) async -> CGImage? {
    guard let document = CGPDFDocument(url as CFURL), let page = document.page(at: index + 1) else { return nil }
    let media = page.getBoxRect(.mediaBox)
    let scale = width / trimSize.width
    let pixelWidth = Int(width.rounded())
    let pixelHeight = Int((trimSize.height * scale).rounded())
    guard let context = CGContext(
      data: nil, width: pixelWidth, height: pixelHeight, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue,
    ) else { return nil }
    // A printed page is white.
    context.setFillColor(UIColor.white.cgColor)
    context.fill(CGRect(x: 0, y: 0, width: pixelWidth, height: pixelHeight))
    context.scaleBy(x: scale, y: scale)
    context.translateBy(x: -media.minX - (media.width - trimSize.width) / 2,
                        y: -media.minY - (media.height - trimSize.height) / 2)
    context.drawPDFPage(page)
    return context.makeImage()
  }
}

extension Engine {
  /// Prepares the background engine of the PDF export. The editor hides every page but the current one, so all pages
  /// are shown again, and they get back the bleed of the style scene, which is off while editing. Empty photo frames
  /// are removed: they have no image to load, so the engine reports them as failed blocks and cancels the export, and
  /// an empty frame does not belong in a printed book anyway.
  /// - Parameter originals: The original photo of each editing copy, by the URI of the copy. The export draws them.
  func prepareBookForExport(originals: [String: String]) throws {
    for page in try scene.getPages() {
      try block.setScopeEnabled(page, key: "layer/visibility", enabled: true)
      try block.setVisible(page, visible: true)
      try block.setBool(page, property: "page/marginEnabled", value: true)
    }
    for slot in try photoBlocks() {
      let photo = try getPhotoFill(slot)
      if photo.isEmpty {
        try block.destroy(slot)
      } else if let original = originals[photo.imageFileURI], let fill = try fillBlock(of: slot) {
        try block.setString(fill, property: "fill/image/imageFileURI", value: original)
      }
    }
  }

  /// Exports the scene as a print PDF with one PDF page for each book page. The pages keep the bleed of the style
  /// scene, which is off while editing, and get crop and registration marks. The PDF is not converted to PDF/X:
  /// that needs a converter such as Ghostscript, which the kit does not add.
  /// - Parameters:
  ///   - originals: The original photo of each editing copy, by the URI of the copy.
  ///   - onProgress: Receives the share of exported pages, from 0 to 1.
  func exportBookPDF(
    originals: [String: String],
    onProgress: @escaping @MainActor @Sendable (Float) -> Void,
  ) async throws -> URL {
    guard let scene = try scene.get() else { throw CancellationError() }
    // highlight-starter-kit-export-pdf
    let options = ExportOptions(
      exportPdfWithHighCompatibility: false,
      exportPdfWithCropMarks: true,
      exportPdfWithRegistrationMarks: true,
    )
    let data = try await block.export(scene, mimeType: .pdf, options: options, onPreExport: {
      try $0.prepareBookForExport(originals: originals)
    }, onProgress: { exported, total in
      if total > 0 {
        onProgress(Float(exported) / Float(total))
      }
    })
    // The PDF holds the full-resolution photos, so it goes into the book's folder, which "Leave" removes.
    try FileManager.default.createDirectory(at: PhotoImport.directory, withIntermediateDirectories: true)
    let url = PhotoImport.directory.appendingPathComponent("Photobook.pdf")
    try data.write(to: url, options: .atomic)
    return url
    // highlight-starter-kit-export-pdf
  }
}
