import Foundation
import IMGLYEngine

@MainActor
func textWrapStyle(engine: Engine) async throws {
  let headline = "Fresh bread and good coffee every morning in the old town"

  // A pixel scene, so the font size is in pixels too.
  let scene = try engine.scene.create(designUnit: .px)
  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 1200)
  try engine.block.setHeight(page, value: 400)
  try engine.block.appendChild(to: scene, child: page)

  // highlight-wrapStyle-createColumns
  func createColumn(x: Float) throws -> DesignBlockID {
    let column = try engine.block.create(.text)
    try engine.block.appendChild(to: page, child: column)
    try engine.block.setPositionX(column, value: x)
    try engine.block.setPositionY(column, value: 110)
    try engine.block.setWidthMode(column, mode: .absolute)
    try engine.block.setWidth(column, value: 330)
    try engine.block.setHeightMode(column, mode: .auto)
    try engine.block.setTextFontSize(column, fontSize: 36)
    try engine.block.replaceText(column, text: headline)
    return column
  }

  let autoColumn = try createColumn(x: 45)
  let balanceColumn = try createColumn(x: 435)
  let prettyColumn = try createColumn(x: 825)
  // highlight-wrapStyle-createColumns

  // highlight-wrapStyle-listStyles
  let wrapStyles = try engine.block.getEnumValues(ofProperty: "text/wrapStyle")
  print("Wrap styles: \(wrapStyles)")
  // highlight-wrapStyle-listStyles

  // highlight-wrapStyle-balance
  try engine.block.setEnum(balanceColumn, property: "text/wrapStyle", value: "Balance")
  // highlight-wrapStyle-balance

  // highlight-wrapStyle-pretty
  try engine.block.setEnum(prettyColumn, property: "text/wrapStyle", value: "Pretty")
  let prettyStyle = try engine.block.getEnum(prettyColumn, property: "text/wrapStyle")
  print("Third column uses \(prettyStyle)")
  // highlight-wrapStyle-pretty

  // highlight-wrapStyle-readLines
  try await engine.block.forceLoadResources([autoColumn, balanceColumn, prettyColumn])

  func readLines(_ block: DesignBlockID) throws -> [String] {
    try (0 ..< engine.block.getTextVisibleLineCount(block)).map { line in
      try engine.block.getTextVisibleLineContent(block, lineIndex: line)
    }
  }

  let autoLines = try readLines(autoColumn)
  let balanceLines = try readLines(balanceColumn)
  let prettyLines = try readLines(prettyColumn)
  print("Auto: \(autoLines)\nBalance: \(balanceLines)\nPretty: \(prettyLines)")
  // highlight-wrapStyle-readLines

  try await engine.captureGuide(page, label: "hero")

  let unknownStyleFails = (try? engine.block.setEnum(balanceColumn, property: "text/wrapStyle", value: "Stable")) == nil
  let styleAfterUnknown = try engine.block.getEnum(balanceColumn, property: "text/wrapStyle")
  assert(unknownStyleFails && styleAfterUnknown == "Balance")
  assert(wrapStyles == ["Auto", "Balance", "Pretty"])
  assert(prettyStyle == "Pretty")
  assert(autoLines.count == 4 && autoLines.last == "town")
  assert(balanceLines == ["Fresh bread and", "good coffee", "every morning", "in the old town"])
  assert(prettyLines.count == autoLines.count && prettyLines.suffix(2) == ["morning in the", "old town"])

  let videoScene = try engine.scene.create(designUnit: .px)
  try engine.block.setEnum(videoScene, property: "scene/mode", value: "Video")
  let videoPage = try engine.block.create(.page)
  try engine.block.setWidth(videoPage, value: 1280)
  try engine.block.setHeight(videoPage, value: 720)
  try engine.block.appendChild(to: videoScene, child: videoPage)
  let captionTrack = try engine.block.create(.captionTrack)
  try engine.block.appendChild(to: videoPage, child: captionTrack)
  let captions = try [headline, "Open every day from seven"].enumerated().map { index, text in
    let caption = try engine.block.create(.caption)
    try engine.block.setString(caption, property: "caption/text", value: text)
    try engine.block.setTimeOffset(caption, offset: 3 * Double(index))
    try engine.block.setDuration(caption, duration: 3)
    try engine.block.appendChild(to: captionTrack, child: caption)
    return caption
  }
  let caption = captions[0]

  // highlight-wrapStyle-captions
  try engine.block.setEnum(caption, property: "caption/wrapStyle", value: "Balance")
  // highlight-wrapStyle-captions

  // The other captions take the style at the next engine update, which runs while this task sleeps.
  // The limit of about 5 s only ends a wait for a style that never syncs.
  var captionStyles: [String] = []
  for _ in 0 ..< 300 {
    captionStyles = try captions.map { try engine.block.getEnum($0, property: "caption/wrapStyle") }
    if captionStyles == ["Balance", "Balance"] {
      break
    }
    try await Task.sleep(nanoseconds: 16_000_000)
  }
  assert(captionStyles == ["Balance", "Balance"])
}
