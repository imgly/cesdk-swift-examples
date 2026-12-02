import ImageIO
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// Copies the photos from the system photo picker into files that the engine can load, and reads their sizes.
enum PhotoImport {
  /// The folder of the open book's files: the loaded photos and the exported PDF. Leaving the book removes it.
  static var directory: URL {
    FileManager.default.temporaryDirectory.appendingPathComponent("photobook-photos")
  }

  /// Loads `items` in their order into the app's temporary directory. A photo that cannot be loaded is left out.
  /// The photos of an earlier book are removed first.
  /// - Parameter onProgress: Receives the share of loaded photos, from 0 to 1.
  @MainActor
  static func load(_ items: [PhotosPickerItem], onProgress: (Double) -> Void) async -> [PhotobookPhoto] {
    removePhotos()
    try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    var photos: [PhotobookPhoto] = []
    for (index, item) in items.enumerated() {
      if let data = try? await item.loadTransferable(type: Data.self),
         let photo = await importPhoto(data, type: item.supportedContentTypes.first, to: directory) {
        photos.append(photo)
      }
      onProgress(Double(index + 1) / Double(items.count))
    }
    return photos
  }

  /// Removes the loaded photos and the PDF, once their book is closed. Books are not saved, so nothing else reads
  /// them.
  static func removePhotos() {
    try? FileManager.default.removeItem(at: directory)
  }

  /// Writes the photo in `data` to `directory`, with a smaller copy for editing when it is large. Returns nil when
  /// the photo cannot be read. `@concurrent` keeps the decode and the encode off the main actor, so the "Creating"
  /// screen keeps moving. The helpers it calls are `nonisolated`, so they stay off the main actor also in an app
  /// whose default actor isolation is the main actor.
  @concurrent
  private static func importPhoto(_ data: Data, type: UTType?, to directory: URL) async -> PhotobookPhoto? {
    guard let url = write(data, type: type, to: directory), let size = pixelSize(of: url) else { return nil }
    let copy = writeEditingCopy(of: url, longEdge: max(size.width, size.height))
    return PhotobookPhoto(
      url: copy ?? url,
      width: size.width,
      height: size.height,
      originalURL: copy == nil ? nil : url,
    )
  }

  /// Writes a JPEG or PNG as it is. Other formats, such as HEIC, are converted to JPEG, which every engine
  /// platform decodes.
  private nonisolated static func write(_ data: Data, type: UTType?, to directory: URL) -> URL? {
    let name = UUID().uuidString
    let output: (data: Data, ext: String)? = if type?.conforms(to: .jpeg) == true {
      (data, "jpg")
    } else if type?.conforms(to: .png) == true {
      (data, "png")
    } else {
      UIImage(data: data)?.jpegData(compressionQuality: 0.9).map { ($0, "jpg") }
    }
    guard let output else { return nil }
    let url = directory.appendingPathComponent(name).appendingPathExtension(output.ext)
    do {
      try output.data.write(to: url, options: .atomic)
      return url
    } catch {
      return nil
    }
  }

  /// Writes a smaller copy of the photo at `url`, which the editor draws instead of the original. A camera photo has
  /// several times the pixels that a phone screen shows, and the pages overview decodes every photo of the book.
  /// The export draws the original again, see `prepareBookForExport(withBleed:originals:)`.
  /// - Returns: The URL of the copy, or nil when the photo is small enough to draw as it is.
  private nonisolated static func writeEditingCopy(of url: URL, longEdge: Int) -> URL? {
    // A phone shows a photo slot at most about 1400 pixels wide.
    let maxEdge = 2048
    guard longEdge > maxEdge, let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
    // The copy carries no EXIF orientation, so the pixels are turned upright.
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: maxEdge,
    ]
    let copyURL = url.deletingPathExtension().appendingPathExtension("copy.jpg")
    guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
          let destination = CGImageDestinationCreateWithURL(
            copyURL as CFURL,
            UTType.jpeg.identifier as CFString,
            1,
            nil,
          )
    else { return nil }
    CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.9] as CFDictionary)
    return CGImageDestinationFinalize(destination) ? copyURL : nil
  }

  /// The pixel size of the photo at a file URL as it is shown, or nil for a remote URL. Only the header is read.
  nonisolated static func pixelSize(of url: URL) -> (width: Int, height: Int)? {
    guard url.isFileURL, let source = CGImageSourceCreateWithURL(url as CFURL, nil),
          let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
          let width = properties[kCGImagePropertyPixelWidth] as? Int,
          let height = properties[kCGImagePropertyPixelHeight] as? Int else { return nil }
    // Orientations 5 to 8 turn the photo by 90 degrees, so its shown width is its stored height.
    let orientation = properties[kCGImagePropertyOrientation] as? Int ?? 1
    return orientation >= 5 ? (height, width) : (width, height)
  }
}
