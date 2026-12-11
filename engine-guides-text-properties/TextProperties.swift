import Foundation
import IMGLYEngine

@MainActor
func textProperties(engine: Engine) async throws {
  // Demo scaffolding: a Pixel-unit page so `text/fontSize` literals interpret
  // as pixels and the captured exports show the rendered output at its
  // intended scale.
  let scene = try engine.scene.create(designUnit: .px)
  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 800)
  try engine.block.setHeight(page, value: 300)
  try engine.block.appendChild(to: scene, child: page)

  let text = try engine.block.create(.text)
  try engine.block.appendChild(to: page, child: text)
  try engine.block.setWidthMode(text, mode: .auto)
  try engine.block.setHeightMode(text, mode: .auto)

  // highlight-replaceText
  try engine.block.replaceText(text, text: "Hello World")
  // highlight-replaceText
  // highlight-replaceText-single-index
  // Add a "!" at the end of the text
  try engine.block.replaceText(text, text: "!", in: "Hello World".endIndex ..< "Hello World".endIndex)
  // highlight-replaceText-single-index
  // highlight-replaceText-range
  // Replace "World" with "CE.SDK"
  try engine.block.replaceText(text, text: "CE.SDK", in: "Hello World".range(of: "World")!)
  // highlight-replaceText-range

  try engine.block.setTextFontSize(text, fontSize: 80)
  try engine.block.setPositionX(text, value: 230)
  try engine.block.setPositionY(text, value: 100)

  try await engine.scene.zoom(to: text, paddingLeft: 100, paddingTop: 100, paddingRight: 100, paddingBottom: 100)

  // highlight-removeText
  // Remove the "Hello "
  try engine.block.removeText(text, from: "Hello CE.SDK".range(of: "Hello ")!)
  // highlight-removeText

  // highlight-setTextColor
  try engine.block.setTextColor(text, color: .rgba(r: 1, g: 1, b: 0))
  // highlight-setTextColor
  // highlight-setTextColor-range
  try engine.block.setTextColor(text, color: .rgba(r: 0, g: 0, b: 0), in: "CE.SDK".range(of: "E.SDK")!)
  // highlight-setTextColor-range
  // highlight-getTextColors
  let allColors = try engine.block.getTextColors(text)
  print("All unique colors: \(allColors)")
  // highlight-getTextColors
  // highlight-getTextColors-range
  let colorsInRange = try engine.block.getTextColors(text, in: "CE.SDK!".range(of: "E.SDK!")!)
  print("Colors in \"E.SDK!\": \(colorsInRange)")
  // highlight-getTextColors-range

  // highlight-setTextBackgroundColor
  try engine.block.setTextBackgroundColor(text, color: .rgba(r: 1, g: 0.9, b: 0.3), in: "CE.SDK".range(of: "CE")!)
  // highlight-setTextBackgroundColor
  // highlight-getTextBackgroundColors
  let allBackgroundColors = try engine.block.getTextBackgroundColors(text)
  print("All unique background colors: \(allBackgroundColors)")
  // highlight-getTextBackgroundColors
  // highlight-setTextBackgroundColorEnabled
  try engine.block.setTextBackgroundColorEnabled(text, enabled: false, in: "CE.SDK".range(of: "CE")!)
  // highlight-setTextBackgroundColorEnabled
  // highlight-getTextBackgroundColorEnabled
  let backgroundEnabled = try engine.block.getTextBackgroundColorEnabled(text, in: "CE.SDK".range(of: "CE")!)
  print("Background states of \"CE\": \(backgroundEnabled)") // [false]
  // highlight-getTextBackgroundColorEnabled
  // highlight-setTextBackgroundColorEnabled-on
  try engine.block.setTextBackgroundColorEnabled(text, enabled: true, in: "CE.SDK".range(of: "CE")!)
  // highlight-setTextBackgroundColorEnabled-on

  // highlight-textBackground-geometry
  try engine.block.setFloat(text, property: "text/backgroundPadding/left", value: 4)
  try engine.block.setFloat(text, property: "text/backgroundPadding/right", value: 4)
  try engine.block.setFloat(text, property: "text/backgroundPadding/top", value: 2)
  try engine.block.setFloat(text, property: "text/backgroundPadding/bottom", value: 2)
  try engine.block.setFloat(text, property: "text/backgroundCornerRadius", value: 4)
  // highlight-textBackground-geometry

  // highlight-backgroundColor-enabled
  try engine.block.setBackgroundColorEnabled(text, enabled: true)
  // highlight-backgroundColor-enabled

  // highlight-backgroundColor-get-set
  let currentBackgroundColor: Color = try engine.block.getColor(text, property: "backgroundColor/color")
  print("Current background color: \(currentBackgroundColor)")
  try engine.block.setColor(text, property: "backgroundColor/color", color: .rgba(r: 0.0, g: 0.0, b: 1.0, a: 1.0))
  // highlight-backgroundColor-get-set

  // highlight-backgroundColor-padding
  try engine.block.setFloat(text, property: "backgroundColor/paddingLeft", value: 8)
  try engine.block.setFloat(text, property: "backgroundColor/paddingTop", value: 8)
  try engine.block.setFloat(text, property: "backgroundColor/paddingRight", value: 8)
  try engine.block.setFloat(text, property: "backgroundColor/paddingBottom", value: 8)
  // highlight-backgroundColor-padding

  // highlight-backgroundColor-cornerRadius
  try engine.block.setFloat(text, property: "backgroundColor/cornerRadius", value: 12)
  // highlight-backgroundColor-cornerRadius

  // Most-evolved positive visual state — captured before setInAnimation makes
  // the text invisible at t=0 and before setFont resets the per-range colors.
  try await engine.captureGuide(page, label: "hero")

  // highlight-backgroundColor-animation
  let animation = try engine.block.createAnimation(AnimationType.slide)
  try engine.block.setEnum(animation, property: "textAnimationWritingStyle", value: "Block")

  try engine.block.setInAnimation(text, animation: animation)
  try engine.block.setOutAnimation(text, animation: animation)
  // highlight-backgroundColor-animation

  // highlight-setTextCase
  try engine.block.setTextCase(text, textCase: .titlecase)
  // highlight-setTextCase

  // highlight-getTextCases
  let textCases = try engine.block.getTextCases(text)
  print("Text cases: \(textCases)")
  // highlight-getTextCases

  let baseURL = try engine.guidesBaseURL

  // highlight-setFont
  let typeface = Typeface(
    name: "Roboto",
    fonts: [
      Font(
        uri: baseURL.appendingPathComponent("ly.img.typeface/fonts/Roboto/Roboto-Bold.ttf"),
        subFamily: "Bold",
        weight: .bold,
        style: .normal,
      ),
      Font(
        uri: baseURL.appendingPathComponent("ly.img.typeface/fonts/Roboto/Roboto-BoldItalic.ttf"),
        subFamily: "Bold Italic",
        weight: .bold,
        style: .italic,
      ),
      Font(
        uri: baseURL.appendingPathComponent("ly.img.typeface/fonts/Roboto/Roboto-Italic.ttf"),
        subFamily: "Italic",
        weight: .normal,
        style: .italic,
      ),
      Font(
        uri: baseURL.appendingPathComponent("ly.img.typeface/fonts/Roboto/Roboto-Regular.ttf"),
        subFamily: "Regular",
        weight: .normal,
        style: .normal,
      ),
    ],
  )
  try engine.block.setFont(text, fontFileURL: typeface.fonts[3].uri, typeface: typeface)
  // highlight-setFont

  // highlight-setTypeface
  try engine.block.setTypeface(text, typeface: typeface, in: "CE.SDK".range(of: "E.SDK")!)
  try engine.block.setTypeface(text, typeface: typeface)
  // highlight-setTypeface

  // highlight-getTypeface
  let currentDefaultTypeface = try engine.block.getTypeface(text)
  print("Default typeface: \(currentDefaultTypeface.name)")
  // highlight-getTypeface

  // highlight-getTypefaces
  let currentTypefaces = try engine.block.getTypefaces(text)
  let currentTypefacesOfRange = try engine.block.getTypefaces(text, in: "CE.SDK".range(of: "E.SDK")!)
  print("Typefaces across the block: \(currentTypefaces.map(\.name))")
  print("Typefaces in \"E.SDK\": \(currentTypefacesOfRange.map(\.name))")
  // highlight-getTypefaces

  // highlight-toggleBold
  if try engine.block.canToggleBoldFont(text) {
    try engine.block.toggleBoldFont(text)
  }
  if try engine.block.canToggleBoldFont(text, in: "CE.SDK".range(of: "E.SDK")!) {
    try engine.block.toggleBoldFont(text, in: "CE.SDK".range(of: "E.SDK")!)
  }
  // highlight-toggleBold

  // highlight-toggleItalic
  if try engine.block.canToggleItalicFont(text) {
    try engine.block.toggleItalicFont(text)
  }
  if try engine.block.canToggleItalicFont(text, in: "CE.SDK".range(of: "E.SDK")!) {
    try engine.block.toggleItalicFont(text, in: "CE.SDK".range(of: "E.SDK")!)
  }
  // highlight-toggleItalic

  // highlight-setTextFontWeight
  try engine.block.setTextFontWeight(text, fontWeight: .bold)
  // highlight-setTextFontWeight

  // highlight-getTextFontWeights
  let fontWeights = try engine.block.getTextFontWeights(text)
  print("Font weights: \(fontWeights)")
  // highlight-getTextFontWeights

  // highlight-setTextFontStyle
  try engine.block.setTextFontStyle(text, fontStyle: .italic)
  // highlight-setTextFontStyle

  // highlight-getTextFontStyles
  let fontStyles = try engine.block.getTextFontStyles(text)
  print("Font styles: \(fontStyles)")
  // highlight-getTextFontStyles

  // highlight-setTextBaselineShift
  // Raise the last character, the exclamation mark, 20 design units
  let content = try engine.block.getString(text, property: "text/text")
  let lastCharacter = content.index(before: content.endIndex) ..< content.endIndex
  try engine.block.setTextBaselineShift(text, baselineShift: 20, in: lastCharacter)
  // highlight-setTextBaselineShift

  // highlight-getTextBaselineShifts
  let baselineShifts = try engine.block.getTextBaselineShifts(text)
  print("Baseline shifts: \(baselineShifts)") // [0.0, 20.0]
  // highlight-getTextBaselineShifts
}
