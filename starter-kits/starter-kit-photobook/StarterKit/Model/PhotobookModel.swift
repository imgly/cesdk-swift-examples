import Foundation

/// The trim size of a photobook. Every page of a book has this size.
struct PhotobookFormat: Hashable, Sendable {
  /// The name of the format in the style scene and layout file names, for example "square".
  let id: String
  /// The name shown in the size picker.
  let name: String
  /// The page width in millimeters.
  let widthMM: Float
  /// The page height in millimeters.
  let heightMM: Float
  /// The picker image, as a resource name in the app bundle.
  let thumbnail: String

  /// The size in centimeters in the device language, for example "22 × 28.6 cm" in English.
  var label: String {
    "\(Self.centimeters(widthMM)) × \(Self.centimeters(heightMM)) cm"
  }

  /// Whole centimeters without a decimal, the others with one, all in the digits of the device language.
  private static func centimeters(_ millimeters: Float) -> String {
    (millimeters / 10).formatted(.number.precision(.fractionLength(0 ... 1)))
  }

  static let portrait = PhotobookFormat(
    id: "portrait", name: "Portrait", widthMM: 220, heightMM: 286, thumbnail: "photobook-size-portrait",
  )
  static let square = PhotobookFormat(
    id: "square", name: "Square", widthMM: 250, heightMM: 250, thumbnail: "photobook-size-square",
  )
  // highlight-starter-kit-book-formats
  static let a4 = PhotobookFormat(id: "a4", name: "A4", widthMM: 210, heightMM: 297, thumbnail: "photobook-size-a4")
  static let a4Landscape = PhotobookFormat(
    id: "a4-landscape", name: "A4 Landscape", widthMM: 297, heightMM: 210, thumbnail: "photobook-size-a4-landscape",
  )

  /// The sizes offered when a book is created, in the order of the picker.
  static let all = [portrait, square, a4, a4Landscape]
  // highlight-starter-kit-book-formats
}

/// The look of a photobook. The design itself, with its typefaces, colors, cover, spine and back, comes from the
/// style scene that ``PhotobookContent`` loads for the style.
struct PhotobookStyle: Hashable, Sendable {
  /// The name of the style in the style scene file names, for example "playful".
  let id: String
  /// The name shown in the style picker.
  let name: String
  /// The picker image, as a resource name in the app bundle.
  let thumbnail: String
  /// The page color of the "Creating" screen, as 0xRRGGBB.
  let pageColor: UInt32
  /// The accent color of the "Creating" screen, as 0xRRGGBB.
  let textColor: UInt32
  /// The captions that "Use examples" writes into the caption placeholders, in page order. They repeat when the
  /// book has more captions.
  let exampleCaptions: [String]

  static let playful = PhotobookStyle(
    id: "playful",
    name: "Playful",
    thumbnail: "photobook-style-playful",
    pageColor: 0xFFF5EF,
    textColor: 0x1E3B2A,
    exampleCaptions: [
      "Tuesday, no plans",
      "Lost twice, on purpose",
      "Gelato before lunch. Twice.",
      "He insisted this was a shortcut",
      "Four flights up, worth it",
      "The cat owned that doorway",
      "We walked 19 kilometres today",
      "Nobody could read the map",
      "Second breakfast, obviously",
      "That fountain, again",
      "Too hot to argue about dinner",
      "One more piazza, then home",
    ],
  )
  static let chic = PhotobookStyle(
    id: "chic",
    name: "Chic",
    thumbnail: "photobook-style-chic",
    pageColor: 0xE6DFD7,
    textColor: 0x111111,
    exampleCaptions: [
      "Golden hour on the Aventine",
      "The long way back through Trastevere",
      "Shutters closed until five",
      "Espresso standing at the bar",
      "Stone worn smooth by August",
      "A courtyard we were not looking for",
      "Orange trees above the river",
      "Evening light on the Tiber",
      "The quiet side of the Pantheon",
      "Laundry lines over Monti",
      "Rain for eleven minutes",
      "Last table on the terrace",
    ],
  )

  /// The styles offered when a book is created. The picker shows them in this order.
  static let all = [playful, chic]
}

/// How the picked photos reach the pages of a new book.
enum PhotoPlacement: CaseIterable, Sendable {
  case autoFill
  case byHand

  var label: String {
    switch self {
    case .autoFill: "Auto-Fill"
    case .byHand: "By Hand"
    }
  }

  var description: String {
    switch self {
    case .autoFill: "Insert photos automatically."
    case .byHand: "Place each photo yourself."
    }
  }
}

/// A photo of a book.
struct PhotobookPhoto: Hashable, Sendable {
  /// The URL that the engine loads.
  let url: URL
  /// The width in pixels as the photo is shown, or 0 when it is not known.
  var width = 0
  /// The height in pixels as the photo is shown, or 0 when it is not known.
  var height = 0
  /// The original photo when `url` is a smaller copy for editing. The size is the size of the original.
  var originalURL: URL?
}

/// The choices of the "Create new Book" screen.
struct PhotobookDraft: Sendable {
  var format = PhotobookFormat.square
  var style = PhotobookStyle.playful
  var placement = PhotoPlacement.autoFill
}

/// What the editor opens.
struct PhotobookSession: Sendable {
  let format: PhotobookFormat
  let style: PhotobookStyle
  /// The picked photos in selection order.
  let photos: [PhotobookPhoto]
  /// How ``photos`` reach the pages.
  let placement: PhotoPlacement
  /// Whether ``photos`` are the example photos, which come with example captions.
  let useExamples: Bool
}
