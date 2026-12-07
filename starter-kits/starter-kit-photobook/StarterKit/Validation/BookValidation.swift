import CoreGraphics
import Foundation
import IMGLYEngine

/// How serious a finding is. Neither blocks the export.
enum FindingSeverity {
  case failed
  case warning
}

/// A check of the book's design.
enum BookCheck {
  case outsidePage
  case protrudesFromPage
  case lowResolution
  case duplicateImage
  case emptyPage
  case placeholderImage
  case placeholderText

  /// The name shown in the check sheet.
  var title: String {
    switch self {
    case .outsidePage: "Outside of page"
    case .protrudesFromPage: "Protrudes from page"
    case .lowResolution: "Low resolution"
    case .duplicateImage: "Duplicate image"
    case .emptyPage: "Empty page"
    case .placeholderImage: "Placeholder image"
    case .placeholderText: "Placeholder text"
    }
  }
}

/// What a block is, for the icon and the name in the check sheet.
enum FindingBlockKind {
  case image
  case text
  case page
  case other
}

struct BookFinding: Identifiable {
  let check: BookCheck
  let block: DesignBlockID
  let severity: FindingSeverity
  let kind: FindingBlockKind

  var id: String {
    "\(check)-\(block)"
  }
}

// highlight-starter-kit-low-resolution-thresholds
/// When a photo counts as too low a resolution to print. Quality is the photo's pixels divided by the pixels its
/// slot needs at the scene's DPI, so 1 is exactly enough.
///
/// These are demo values. Adjust them for production print.
enum LowResolutionThresholds {
  static let failed: Float = 0.15
  static let warning: Float = 0.25
}

// highlight-starter-kit-low-resolution-thresholds

/// How much of a block may sit outside its page before it counts as protruding. A full-bleed photo is larger than the
/// page on purpose, so only a block that leaves a tenth of itself outside is reported.
private let pageOverlapThreshold: Float = 0.9

extension Engine {
  /// Runs every check on the scene.
  /// - Parameter photoSize: Returns the pixel width and height of the photo at a URI, or nil when it is not known. A
  ///   photo of unknown size passes the low resolution check.
  func validateBook(photoSize: (String) async -> (width: Int, height: Int)?) async throws -> [BookFinding] {
    var findings: [BookFinding] = []
    func add(_ check: BookCheck, _ blocks: [DesignBlockID], _ severity: FindingSeverity) throws {
      for item in blocks {
        try findings.append(BookFinding(check: check, block: item, severity: severity, kind: kindOf(item)))
      }
    }

    let overlaps = try overlapsWithPage()
    try add(.outsidePage, overlaps.filter { $0.overlap == 0 }.map(\.block), .failed)
    try add(.protrudesFromPage, overlaps.filter { $0.overlap > 0 && $0.overlap < pageOverlapThreshold }
      .map(\.block), .warning)

    for photo in try photoBlocks() where try !isUnfilledImageSlot(photo) {
      let quality = try await imageQuality(photo, photoSize: photoSize)
      guard block.isValid(photo) else { continue }
      if quality < LowResolutionThresholds.failed {
        try add(.lowResolution, [photo], .failed)
      } else if quality < LowResolutionThresholds.warning {
        try add(.lowResolution, [photo], .warning)
      }
    }

    try add(.duplicateImage, duplicateImageBlocks(), .warning)
    try add(.emptyPage, scene.getPages().filter { try block.getChildren($0).isEmpty }, .warning)
    try add(.placeholderImage, photoBlocks().filter { try isUnfilledImageSlot($0) }, .warning)
    try add(.placeholderText, block.find(byType: .text).filter { try isPlaceholderText($0) }, .warning)
    return try sortedByPage(findings)
  }

  /// Sorts `findings` by their page, in the order of the pages overview. Within a page the check order stays. A
  /// finding whose block is gone goes last.
  private func sortedByPage(_ findings: [BookFinding]) throws -> [BookFinding] {
    let pageOrder = try Dictionary(uniqueKeysWithValues: scene.getPages().enumerated().map { ($1, $0) })
    func pageIndex(_ finding: BookFinding) -> Int {
      guard block.isValid(finding.block) else { return .max }
      let page = finding.kind == .page ? finding.block : try? parentPage(finding.block)
      return page.flatMap { pageOrder[$0] } ?? .max
    }
    // `sorted` is not stable, so the original position breaks ties.
    return findings.enumerated()
      .map { (page: pageIndex($1), position: $0, finding: $1) }
      .sorted { ($0.page, $0.position) < ($1.page, $1.position) }
      .map(\.finding)
  }

  private func kindOf(_ item: DesignBlockID) throws -> FindingBlockKind {
    if try isPhotoBlock(item) {
      return .image
    }
    switch try block.getType(item) {
    case DesignBlockType.text.rawValue: return .text
    case DesignBlockType.page.rawValue: return .page
    default: return .other
    }
  }

  /// The share of each text and graphic that lies on its own page, from 0 to 1.
  private func overlapsWithPage() throws -> [(block: DesignBlockID, overlap: Float)] {
    var result: [(block: DesignBlockID, overlap: Float)] = []
    for item in try block.find(byType: .text) + block.find(byType: .graphic) {
      guard let page = try parentPage(item), let box = try? pageLocalBox(item, page: page),
            let pageWidth = try? block.getFrameWidth(page),
            let pageHeight = try? block.getFrameHeight(page) else { continue }
      let share = shareOnPage(box.minX, box.maxX, limit: CGFloat(pageWidth))
        * shareOnPage(box.minY, box.maxY, limit: CGFloat(pageHeight))
      result.append((item, share))
    }
    return result
  }

  /// The share of the span from `low` to `high` that lies between 0 and `limit`. A line has no width or no height, so
  /// on that axis the share is 1 when it lies inside the page and 0 when not.
  private func shareOnPage(_ low: CGFloat, _ high: CGFloat, limit: CGFloat) -> Float {
    guard high > low else { return low >= 0 && low <= limit ? 1 : 0 }
    return Float(max(0, min(high, limit) - max(low, 0)) / (high - low))
  }

  /// The box of `item` relative to the corner of `page`. The global boxes of both come from the same layout, so their
  /// difference holds while the stacked pages move.
  private func pageLocalBox(
    _ item: DesignBlockID,
    page: DesignBlockID,
  ) throws -> CGRect {
    try CGRect(
      x: CGFloat(block.getGlobalBoundingBoxX(item) - block.getGlobalBoundingBoxX(page)),
      y: CGFloat(block.getGlobalBoundingBoxY(item) - block.getGlobalBoundingBoxY(page)),
      width: CGFloat(block.getGlobalBoundingBoxWidth(item)),
      height: CGFloat(block.getGlobalBoundingBoxHeight(item)),
    )
  }

  /// The photo blocks that share a photo with another block. Empty slots are the placeholder check's.
  private func duplicateImageBlocks() throws -> [DesignBlockID] {
    let photos = try photoBlocks().filter { try !isUnfilledImageSlot($0) }
    let urisByBlock = try photos.map { photo -> (DesignBlockID, Set<String>) in
      let fill = try getPhotoFill(photo)
      let uris = [fill.imageFileURI] + fill.sourceSet.map(\.uri.absoluteString)
      return (photo, Set(uris.filter { !$0.isEmpty }))
    }
    var counts: [String: Int] = [:]
    for (_, uris) in urisByBlock {
      for uri in uris {
        counts[uri, default: 0] += 1
      }
    }
    return urisByBlock.filter { $0.1.contains { counts[$0, default: 0] > 1 } }.map(\.0)
  }

  /// The print quality of a photo: its pixels divided by the pixels its slot needs at the scene's DPI, taking the
  /// crop into account. 1 when the photo or the slot cannot be measured.
  private func imageQuality(
    _ photo: DesignBlockID,
    photoSize: (String) async -> (width: Int, height: Int)?,
  ) async throws -> Float {
    guard let scene = try scene.get(),
          let frameWidth = try? block.getFrameWidth(photo),
          let frameHeight = try? block.getFrameHeight(photo) else { return 1 }
    let unit = try block.getEnum(scene, property: "scene/designUnit")
    let dpi = try block.getFloat(scene, property: "scene/dpi")
    func toPixels(_ value: Float) -> Float {
      switch unit {
      case "Pixel": value
      case "Millimeter": value * dpi / 25.4
      default: value * dpi
      }
    }
    guard let size = try await photoSize(getPhotoFill(photo).uri), size.width > 0, size.height > 0,
          block.isValid(photo) else { return 1 }
    let scaleX = try block.getCropScaleX(photo)
    let scaleY = try block.getCropScaleY(photo)
    let coverRatio = max(
      toPixels(frameWidth) / (Float(size.width) / (scaleX == 0 ? 1 : scaleX)),
      toPixels(frameHeight) / (Float(size.height) / (scaleY == 0 ? 1 : scaleY)),
    )
    return 1 / coverRatio
  }
}
