import Foundation
import IMGLYEngine

@MainActor
func textVerticalText(engine: Engine) async throws {
  let scene = try engine.scene.create(designUnit: .px)
  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 800)
  try engine.block.setHeight(page, value: 600)
  try engine.block.appendChild(to: scene, child: page)

  // highlight-verticalText-createText
  let text = try engine.block.create(.text)
  try engine.block.replaceText(text, text: "縦書きの文章です。CE.SDK 2026年")
  try engine.block.setPositionX(text, value: 300)
  try engine.block.setPositionY(text, value: 50)
  try engine.block.setTextFontSize(text, fontSize: 48)
  try engine.block.appendChild(to: page, child: text)
  // Noto Sans JP has vertical metrics and vertical punctuation forms. Use the SC or KR file of the same folder
  // for Chinese or Korean text.
  let notoSansJP = Typeface(name: "Noto Sans JP", fonts: [
    Font(
      uri: URL(
        string: "https://cdn.jsdelivr.net/gh/notofonts/noto-cjk@Sans2.004/Sans/SubsetOTF/JP/NotoSansJP-Regular.otf",
      )!,
      subFamily: "Regular",
      weight: .normal,
      style: .normal,
    ),
  ])
  try engine.block.setTypeface(text, typeface: notoSansJP)
  // highlight-verticalText-createText

  // highlight-verticalText-listModes
  let writingModes = try engine.block.getEnumValues(ofProperty: "text/writingMode")
  // highlight-verticalText-listModes

  // highlight-verticalText-setVertical
  try engine.block.setEnum(text, property: "text/writingMode", value: "VerticalRightToLeft")
  let writingMode = try engine.block.getEnum(text, property: "text/writingMode")
  // highlight-verticalText-setVertical

  // highlight-verticalText-fixedHeight
  // In vertical mode the height sets the column length, so the text wraps into a new column on its left.
  try engine.block.setHeightMode(text, mode: .absolute)
  try engine.block.setHeight(text, value: 400)
  try engine.block.setWidthMode(text, mode: .auto)
  // highlight-verticalText-fixedHeight

  // highlight-verticalText-setVerticalLeftToRight
  // Columns start at the left edge and follow to the right.
  let leftToRightText = try engine.block.duplicate(text)
  try engine.block.setEnum(leftToRightText, property: "text/writingMode", value: "VerticalLeftToRight")
  try engine.block.setPositionX(leftToRightText, value: 560)
  try engine.block.setPositionY(leftToRightText, value: 50)
  // highlight-verticalText-setVerticalLeftToRight

  // highlight-verticalText-setHorizontal
  let horizontalText = try engine.block.duplicate(text)
  try engine.block.setEnum(horizontalText, property: "text/writingMode", value: "Horizontal")
  try engine.block.setHeightMode(horizontalText, mode: .auto)
  try engine.block.setPositionX(horizontalText, value: 40)
  try engine.block.setPositionY(horizontalText, value: 500)
  try engine.block.setTextFontSize(horizontalText, fontSize: 32)
  // highlight-verticalText-setHorizontal

  assert(writingModes.contains("VerticalRightToLeft"))
  assert(writingModes.contains("VerticalLeftToRight"))
  assert(writingMode == "VerticalRightToLeft")
  let leftToRightMode = try engine.block.getEnum(leftToRightText, property: "text/writingMode")
  assert(leftToRightMode == "VerticalLeftToRight")
  let horizontalMode = try engine.block.getEnum(horizontalText, property: "text/writingMode")
  assert(horizontalMode == "Horizontal")
}
