import Foundation
import IMGLYEngine

/// A 16 x 12 pixel gradient as a JPEG XL file, synthetic and CC0.
private let jpegXLSample = "data:image/jxl;base64," +
  "/wpYMLChuBAATIAoAJABtZ/gJYzN9lwoGCSMomDEBsRgmDF4uBisz4XzjP/f4f////9H/nP+gsY1/6/RAJD9M4xnyl0/lVCeaRhjSJCD" +
  "AYhUkkiEyMb2K4gWVND7x7/76Z7JuCSkoAMIAAAAyJqHhLRFBQ=="

@MainActor
func imageFormatTraits(engine: Engine) async throws -> Blob {
  let scene = try engine.scene.create()
  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 800)
  try engine.block.setHeight(page, value: 600)
  try engine.block.appendChild(to: scene, child: page)

  // highlight-imageFormatTraits-import
  let imageFill = try engine.block.createFill(.image)
  try engine.block.setURL(
    imageFill,
    property: "fill/image/imageFileURI",
    value: URL(string: jpegXLSample)!,
  )

  let image = try engine.block.create(.graphic)
  try engine.block.setShape(image, shape: engine.block.createShape(.rect))
  try engine.block.setFill(image, fill: imageFill)
  try engine.block.setWidth(image, value: 800)
  try engine.block.setHeight(image, value: 600)
  try engine.block.appendChild(to: page, child: image)
  // highlight-imageFormatTraits-import

  // highlight-imageFormatTraits-export
  return try await engine.block.export(
    page,
    mimeType: "image/tiff",
    options: ExportOptions(encoderOptions: #"{"compression":"deflate"}"#),
  )
  // highlight-imageFormatTraits-export
}
