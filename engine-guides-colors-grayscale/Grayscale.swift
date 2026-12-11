import Foundation
import IMGLYEngine

struct GrayscaleGuideResult {
  let saturation: Float
  let fillColor: Color
  let strokeColor: Color
  let fromRGB: Color
  let asRGB: Color
  let sceneString: String
  let grayPDF: Data
  let grayPNG: Data
}

/// Turns a design gray and exports it in one gray channel.
/// - Parameter grayProfileURL: A Gray ICC profile, such as a file in your app bundle.
@MainActor
func grayscale(engine: Engine, grayProfileURL: URL) async throws -> GrayscaleGuideResult {
  let scene = try engine.scene.create()
  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 800)
  try engine.block.setHeight(page, value: 600)
  try engine.block.appendChild(to: scene, child: page)

  let baseURL = try engine.guidesBaseURL
  let imageURL = baseURL.appendingPathComponent("ly.img.image/images/sample_1.jpg")
  let imageBlock = try engine.block.create(.graphic)
  try engine.block.setShape(imageBlock, shape: engine.block.createShape(.rect))
  let imageFill = try engine.block.createFill(.image)
  try engine.block.setURL(imageFill, property: "fill/image/imageFileURI", value: imageURL)
  try engine.block.setFill(imageBlock, fill: imageFill)
  try engine.block.setWidth(imageBlock, value: 240)
  try engine.block.setHeight(imageBlock, value: 240)
  try engine.block.setPositionX(imageBlock, value: 20)
  try engine.block.setPositionY(imageBlock, value: 20)
  try engine.block.appendChild(to: page, child: imageBlock)

  // highlight-grayscale-blackAndWhite
  // Remove the color of the image. The rest of the design keeps its colors.
  if try engine.block.supportsEffects(imageBlock) {
    let adjustments = try engine.block.createEffect(.adjustments)
    try engine.block.setFloat(adjustments, property: "effect/adjustments/saturation", value: -1)
    try engine.block.appendEffect(imageBlock, effectID: adjustments)
  }
  // highlight-grayscale-blackAndWhite

  // highlight-grayscale-duotone
  // Map the shadows and highlights of a second image to two colors.
  let duotoneBlock = try engine.block.duplicate(imageBlock)
  try engine.block.setPositionX(duotoneBlock, value: 280)
  // removeEffect detaches the copied effect, so destroy it too.
  let duotoneCopiedAdjustments = try engine.block.getEffects(duotoneBlock)[0]
  try engine.block.removeEffect(duotoneBlock, index: 0)
  try engine.block.destroy(duotoneCopiedAdjustments)
  let duotone = try engine.block.createEffect(.duotoneFilter)
  try engine.block.setColor(
    duotone,
    property: "effect/duotone_filter/darkColor",
    color: .rgba(r: 0.1, g: 0.1, b: 0.2, a: 1),
  )
  try engine.block.setColor(
    duotone,
    property: "effect/duotone_filter/lightColor",
    color: .rgba(r: 0.95, g: 0.9, b: 0.8, a: 1),
  )
  try engine.block.setFloat(duotone, property: "effect/duotone_filter/intensity", value: 1)
  try engine.block.appendEffect(duotoneBlock, effectID: duotone)
  // highlight-grayscale-duotone

  // highlight-grayscale-lut
  // Or apply a black-and-white LUT to a third image.
  let lutBlock = try engine.block.duplicate(imageBlock)
  try engine.block.setPositionX(lutBlock, value: 540)
  // removeEffect detaches the copied effect, so destroy it too.
  let lutCopiedAdjustments = try engine.block.getEffects(lutBlock)[0]
  try engine.block.removeEffect(lutBlock, index: 0)
  try engine.block.destroy(lutCopiedAdjustments)
  let lutFilter = try engine.block.createEffect(.lutFilter)
  try engine.block.setURL(
    lutFilter,
    property: "effect/lut_filter/lutFileURI",
    value: baseURL.appendingPathComponent("ly.img.filter.lut/LUTs/imgly_lut_bw_5_5_128.png"),
  )
  try engine.block.setInt(lutFilter, property: "effect/lut_filter/horizontalTileCount", value: 5)
  try engine.block.setInt(lutFilter, property: "effect/lut_filter/verticalTileCount", value: 5)
  try engine.block.setFloat(lutFilter, property: "effect/lut_filter/intensity", value: 1)
  try engine.block.appendEffect(lutBlock, effectID: lutFilter)
  // highlight-grayscale-lut

  try await engine.captureGuide(page, label: "after-effects")

  // highlight-grayscale-grayColor
  // A Gray color has a gray value from 0.0 (black) to 1.0 (white) and a tint.
  let darkGray = Color.gray(gray: 0.2, tint: 1)
  let rect = try engine.block.create(.graphic)
  try engine.block.setShape(rect, shape: engine.block.createShape(.rect))
  let rectFill = try engine.block.createFill(.color)
  try engine.block.setColor(rectFill, property: "fill/color/value", color: darkGray)
  try engine.block.setFill(rect, fill: rectFill)
  try engine.block.setWidth(rect, value: 760)
  try engine.block.setHeight(rect, value: 280)
  try engine.block.setPositionX(rect, value: 20)
  try engine.block.setPositionY(rect, value: 300)
  try engine.block.appendChild(to: page, child: rect)

  // The stroke uses the same black ink at half strength.
  try engine.block.setStrokeEnabled(rect, enabled: true)
  try engine.block.setStrokeWidth(rect, width: 8)
  try engine.block.setStrokeColor(rect, color: .gray(gray: 0, tint: 0.5))
  // highlight-grayscale-grayColor

  // Most-evolved scene, promoted to the guide's hero image.
  try await engine.captureGuide(page, label: "hero")

  // highlight-grayscale-grayConvert
  // Convert any color to Gray, and a Gray color to sRGB.
  let fromRGB = try engine.editor.convertColorToColorSpace(
    color: .rgba(r: 0.2, g: 0.4, b: 0.8, a: 1),
    colorSpace: .gray,
  )
  print("sRGB blue as Gray: \(fromRGB)")
  let asRGB = try engine.editor.convertColorToColorSpace(color: darkGray, colorSpace: .sRGB)
  print("Gray 0.2 as sRGB: \(asRGB)")
  // highlight-grayscale-grayConvert

  // highlight-grayscale-grayCheck
  if case let .gray(gray, tint) = try engine.block.getColor(rectFill, property: "fill/color/value") {
    print("Gray \(gray), tint \(tint)")
  }
  // highlight-grayscale-grayCheck

  // highlight-grayscale-graySoftProof
  // Turn on the editor soft proof with the Gray target.
  try engine.editor.setSoftProofColorSpace(.gray)
  engine.editor.setSoftProofEnabled(true)
  // highlight-grayscale-graySoftProof
  engine.editor.setSoftProofEnabled(false)

  let sceneString = try await engine.scene.saveToString()

  // highlight-grayscale-grayProfile
  // A Gray export converts into the profile of the Output Gray slot.
  try await engine.scene.setDocumentColorProfile(
    ProfileSlot(role: .output, space: .gray),
    from: grayProfileURL,
  )
  // highlight-grayscale-grayProfile

  // highlight-grayscale-exportPDF
  let grayPDF = try await engine.block.export(
    page,
    mimeType: .pdf,
    options: ExportOptions(
      outputColorSpace: .gray,
      outputProfileMode: .convert,
      embedProfiles: true,
    ),
  )
  // highlight-grayscale-exportPDF

  // highlight-grayscale-exportRaster
  let grayPNG = try await engine.block.export(
    page,
    mimeType: .png,
    options: ExportOptions(outputColorSpace: .gray, outputProfileMode: .assign),
  )
  // highlight-grayscale-exportRaster

  let adjustments = try engine.block.getEffects(imageBlock)[0]
  return GrayscaleGuideResult(
    saturation: try engine.block.getFloat(adjustments, property: "effect/adjustments/saturation"),
    fillColor: try engine.block.getColor(rectFill, property: "fill/color/value"),
    strokeColor: try engine.block.getStrokeColor(rect),
    fromRGB: fromRGB,
    asRGB: asRGB,
    sceneString: sceneString,
    grayPDF: grayPDF,
    grayPNG: grayPNG,
  )
}
