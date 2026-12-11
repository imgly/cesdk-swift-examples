// highlight-font-size-limits
import Foundation
import IMGLYEngine

@MainActor
func fontSizeLimits(engine: Engine) async throws {
  // highlight-font-size-limits-setup
  let scene = try engine.scene.create()

  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 800)
  try engine.block.setHeight(page, value: 600)
  try engine.block.appendChild(to: scene, child: page)

  let text = try engine.block.create(.text)
  try engine.block.replaceText(text, text: "Hello World")
  try engine.block.appendChild(to: page, child: text)
  // highlight-font-size-limits-setup

  // highlight-font-size-limits-set
  // Keep every font size between 12 and 72 points.
  try engine.editor.setSettingFloat("text/minFontSize", value: 12)
  try engine.editor.setSettingFloat("text/maxFontSize", value: 72)
  // highlight-font-size-limits-set

  // highlight-font-size-limits-clamp
  // A size above the maximum becomes 72.
  try engine.block.setTextFontSize(text, fontSize: 200)
  let fontSizes = try engine.block.getTextFontSizes(text)
  // highlight-font-size-limits-clamp

  // highlight-font-size-limits-remove
  // 0 removes the limit.
  try engine.editor.setSettingFloat("text/minFontSize", value: 0)
  try engine.editor.setSettingFloat("text/maxFontSize", value: 0)
  // highlight-font-size-limits-remove

  // highlight-allowed-typefaces-set
  // Allow only these typefaces in this text block.
  try engine.block.setTextAllowedTypefaces(text, typefaceNames: ["Roboto", "Inter"])
  // highlight-allowed-typefaces-set

  // highlight-allowed-typefaces-read
  let allowedTypefaces = try engine.block.getTextAllowedTypefaces(text)
  // highlight-allowed-typefaces-read

  // highlight-allowed-typefaces-remove
  // An empty list allows all typefaces again.
  try engine.block.setTextAllowedTypefaces(text, typefaceNames: [])
  // highlight-allowed-typefaces-remove

  _ = (fontSizes, allowedTypefaces)
}

// highlight-font-size-limits
