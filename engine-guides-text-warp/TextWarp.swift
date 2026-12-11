import IMGLYEngine

@MainActor
func textWarp(engine: Engine) async throws {
  // Demo scaffolding: a page that frames the warped text for the captures below.
  let scene = try engine.scene.create(designUnit: .px)
  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 800)
  try engine.block.setHeight(page, value: 500)
  try engine.block.appendChild(to: scene, child: page)

  // highlight-textWarp-createText
  let text = try engine.block.create(.text)
  try engine.block.appendChild(to: page, child: text)
  try engine.block.setWidthMode(text, mode: .auto)
  try engine.block.setHeightMode(text, mode: .auto)
  try engine.block.replaceText(text, text: "WARPED TEXT")
  try engine.block.setTextFontSize(text, fontSize: 96)
  try engine.block.setPositionX(text, value: 100)
  try engine.block.setPositionY(text, value: 150)
  // highlight-textWarp-createText

  // highlight-textWarp-listStyles
  let styles = try engine.block.getEnumValues(ofProperty: "text/warpStyle")
  print("Warp styles:", styles)
  // highlight-textWarp-listStyles

  // highlight-textWarp-setStyle
  try engine.block.setEnum(text, property: "text/warpStyle", value: "Arch")
  let warpStyle = try engine.block.getEnum(text, property: "text/warpStyle")
  print("Warp style:", warpStyle)
  // highlight-textWarp-setStyle

  try await engine.captureGuide(page, label: "after-set-style")

  // highlight-textWarp-bend
  try engine.block.setFloat(text, property: "text/warpBend", value: 0.7)
  let bend = try engine.block.getFloat(text, property: "text/warpBend")
  print("Bend:", bend)
  // highlight-textWarp-bend

  // highlight-textWarp-distortion
  try engine.block.setFloat(text, property: "text/warpHorizontalDistortion", value: 0.3)
  try engine.block.setFloat(text, property: "text/warpVerticalDistortion", value: -0.2)
  // highlight-textWarp-distortion

  try await engine.captureGuide(page, label: "hero")

  // highlight-textWarp-reset
  try engine.block.setEnum(text, property: "text/warpStyle", value: "None")
  // highlight-textWarp-reset

  try await engine.captureGuide(page, label: "after-reset")
}
