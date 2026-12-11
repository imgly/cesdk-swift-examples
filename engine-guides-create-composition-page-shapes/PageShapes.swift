import Foundation
import IMGLYEngine

@MainActor
func pageShapes(engine: Engine) async throws {
  let scene = try engine.scene.create()
  try engine.scene.setAutoLayout(.horizontal)

  // highlight-pageShapes-allow
  try engine.editor.setSettingBool("page/allowShapeChange", value: true)
  // highlight-pageShapes-allow

  // Each sticker is a square page with a colored block that covers it.
  let stickerColors: [Color] = [
    .rgba(r: 0.95, g: 0.45, b: 0.2, a: 1),
    .rgba(r: 0.13, g: 0.36, b: 0.6, a: 1),
    .rgba(r: 0.85, g: 0.15, b: 0.3, a: 1),
  ]
  var pages: [DesignBlockID] = []
  for color in stickerColors {
    let page = try engine.block.create(.page)
    try engine.block.setWidth(page, value: 600)
    try engine.block.setHeight(page, value: 600)
    try engine.block.appendChild(to: scene, child: page)

    let artwork = try engine.block.create(.graphic)
    try engine.block.setShape(artwork, shape: engine.block.createShape(.rect))
    let fill = try engine.block.createFill(.color)
    try engine.block.setColor(fill, property: "fill/color/value", color: color)
    try engine.block.setFill(artwork, fill: fill)
    try engine.block.setWidth(artwork, value: 600)
    try engine.block.setHeight(artwork, value: 600)
    try engine.block.appendChild(to: page, child: artwork)
    pages.append(page)
  }
  let roundPage = pages[0]
  let hexagonPage = pages[1]
  let heartPage = pages[2]

  // highlight-pageShapes-checkSupport
  // true only while page/allowShapeChange is on
  let pagesTakeShapes = try engine.block.supportsShape(roundPage)
  print("Pages take shapes:", pagesTakeShapes)
  // highlight-pageShapes-checkSupport

  // highlight-pageShapes-ellipse
  try setPageShape(engine: engine, page: roundPage, shape: engine.block.createShape(.ellipse))
  // highlight-pageShapes-ellipse
  try await engine.captureGuide(roundPage, label: "round")

  // highlight-pageShapes-polygon
  let hexagon = try engine.block.createShape(.polygon)
  try engine.block.setInt(hexagon, property: "shape/polygon/sides", value: 6)
  try setPageShape(engine: engine, page: hexagonPage, shape: hexagon)
  // highlight-pageShapes-polygon
  try await engine.captureGuide(hexagonPage, label: "hexagon")

  // highlight-pageShapes-customPath
  // The heart is drawn in a 100 × 100 coordinate space.
  let heart = try engine.block.createShape(.vectorPath)
  try engine.block.setString(
    heart,
    property: "shape/vector_path/path",
    value: "M 50 30 A 20 20 0 0 1 90 30 Q 90 60 50 90 Q 10 60 10 30 A 20 20 0 0 1 50 30 Z",
  )
  try engine.block.setFloat(heart, property: "shape/vector_path/width", value: 100)
  try engine.block.setFloat(heart, property: "shape/vector_path/height", value: 100)
  try setPageShape(engine: engine, page: heartPage, shape: heart)
  // highlight-pageShapes-customPath
  try await engine.captureGuide(heartPage, label: "hero")

  // highlight-pageShapes-export
  let exportsDirectory = FileManager.default.temporaryDirectory

  // Each export is clipped to the page shape. The corners of the PNG are transparent.
  for (name, page) in [("round", roundPage), ("hexagon", hexagonPage), ("heart", heartPage)] {
    let image = try await engine.block.export(page, mimeType: .png)
    try image.write(to: exportsDirectory.appendingPathComponent("\(name).png"))
  }
  // highlight-pageShapes-export

  // highlight-pageShapes-bleed
  // A scale of 1.1 offsets the outline by 5 % of the shorter page side, 30 px here.
  try engine.block.setBool(heartPage, property: "page/marginEnabled", value: true)
  try engine.block.setFloat(heartPage, property: "page/marginScale", value: 1.1)

  let heartWithBleed = try await engine.block.export(heartPage, mimeType: .png)
  try heartWithBleed.write(to: exportsDirectory.appendingPathComponent("heart-with-bleed.png"))
  let heartWithBleedPDF = try await engine.block.export(heartPage, mimeType: .pdf)
  try heartWithBleedPDF.write(to: exportsDirectory.appendingPathComponent("heart-with-bleed.pdf"))
  // highlight-pageShapes-bleed
  try await engine.captureGuide(heartPage, label: "bleed")
}

// highlight-pageShapes-setPageShape
@MainActor
private func setPageShape(engine: Engine, page: DesignBlockID, shape: DesignBlockID) throws {
  // setShape does not destroy the shape it replaces, so destroy it here.
  let previousShape = try engine.block.getShape(page)
  try engine.block.setShape(page, shape: shape)
  if let previousShape {
    try engine.block.destroy(previousShape)
  }
}

// highlight-pageShapes-setPageShape
