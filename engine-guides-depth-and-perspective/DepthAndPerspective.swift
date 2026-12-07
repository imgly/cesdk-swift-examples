import Foundation
import IMGLYEngine

@MainActor
func depthAndPerspective(engine: Engine) async throws {
  let baseURL = try engine.guidesBaseURL
  let scene = try engine.scene.create(designUnit: .px)
  // 72 DPI, so a font size in points matches the same number of pixels
  try engine.block.setFloat(scene, property: "scene/dpi", value: 72)
  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 1920)
  try engine.block.setHeight(page, value: 1080)
  try engine.block.appendChild(to: scene, child: page)
  try engine.block.setDuration(page, duration: 8)

  // An image block of the given frame that lasts as long as the page
  func addImage(_ name: String, x: Float, y: Float, width: Float, height: Float) throws -> DesignBlockID {
    let block = try engine.block.create(.graphic)
    try engine.block.setShape(block, shape: engine.block.createShape(.rect))
    let fill = try engine.block.createFill(.image)
    try engine.block.setURL(
      fill,
      property: "fill/image/imageFileURI",
      value: baseURL.appendingPathComponent("ly.img.image/images/\(name)"),
    )
    try engine.block.setFill(block, fill: fill)
    try engine.block.setPositionX(block, value: x)
    try engine.block.setPositionY(block, value: y)
    try engine.block.setWidth(block, value: width)
    try engine.block.setHeight(block, value: height)
    try engine.block.setContentFillMode(block, mode: .cover)
    try engine.block.setDuration(block, duration: 8)
    return block
  }

  // The title is added first, so without sorting the other layers would cover it.
  let title = try engine.block.create(.text)
  try engine.block.replaceText(title, text: "Depth and Perspective")
  try engine.block.setTextFontSize(title, fontSize: 80)
  try engine.block.setPositionX(title, value: 760)
  try engine.block.setPositionY(title, value: 560)
  try engine.block.setWidth(title, value: 700)
  try engine.block.setHeightMode(title, mode: .auto)
  try engine.block.setDuration(title, duration: 8)
  try engine.block.appendChild(to: page, child: title)

  // The background is far away, so it shrinks. It is 2.2 times the page size, so it still covers the page.
  let background = try addImage("sample_1.jpg", x: -1152, y: -648, width: 4224, height: 2376)
  try engine.block.appendChild(to: page, child: background)
  let card = try addImage("sample_2.jpg", x: 510, y: 190, width: 900, height: 600)
  try engine.block.appendChild(to: page, child: card)

  // highlight-depthAndPerspective-layers
  // Positive depth is farther from the camera, negative depth nearer.
  try engine.block.setFloat(background, property: "transform/z", value: 600)
  try engine.block.setFloat(card, property: "transform/z", value: 200)
  try engine.block.setFloat(title, property: "transform/z", value: -150)
  // highlight-depthAndPerspective-layers

  // highlight-depthAndPerspective-lens
  // A block at depth z scales by perspective / (perspective + z - camera/z) about the page centre:
  // the background by 1000 / 1600, the title by 1000 / 850.
  try engine.block.setFloat(page, property: "camera/perspective", value: 1000)
  // highlight-depthAndPerspective-lens

  // highlight-depthAndPerspective-sort
  // Draw the page's children from the farthest to the nearest
  try engine.block.setBool(page, property: "camera/sortByDepth", value: true)
  // highlight-depthAndPerspective-sort

  try await engine.captureGuide(page, label: "after-sort")

  // highlight-depthAndPerspective-pushIn
  // The camera moves 300 units towards the page in the first 4 seconds.
  // The near title grows faster than the far background.
  try engine.block.setKeyframes(page, property: "camera/z", keyframes: [
    Keyframe(time: 0, value: .float(0)),
    Keyframe(time: 0.5, value: .float(300)),
  ])
  // highlight-depthAndPerspective-pushIn

  // highlight-depthAndPerspective-parallax
  // In the last 4 seconds the camera pans 300 units to the right. Deeper layers move less, which gives parallax.
  try engine.block.setKeyframes(page, property: "camera/offset/x", keyframes: [
    Keyframe(time: 0.5, value: .float(0)),
    Keyframe(time: 1, value: .float(300)),
  ])
  // highlight-depthAndPerspective-parallax

  // highlight-depthAndPerspective-tilt
  // The tilt turns about the anchor, so the card swings about its centre.
  // Angles are in radians, the default angle unit of the scene.
  try engine.block.setFloat(card, property: "transform/anchor/x", value: 450)
  try engine.block.setFloat(card, property: "transform/anchor/y", value: 300)
  try engine.block.setKeyframes(card, property: "transform/rotation/y", keyframes: [
    Keyframe(time: 0, value: .float(-0.5)),
    Keyframe(time: 1, value: .float(0.5)),
  ])
  // highlight-depthAndPerspective-tilt

  // highlight-depthAndPerspective-rackFocus
  // The aperture is the diameter of the lens. The focus moves from the title to the card and then to the background.
  try engine.block.setFloat(page, property: "camera/aperture", value: 40)
  try engine.block.setKeyframes(page, property: "camera/focusZ", keyframes: [
    Keyframe(time: 0, value: .float(-150)),
    Keyframe(time: 0.5, value: .float(200)),
    Keyframe(time: 1, value: .float(600)),
  ])
  // highlight-depthAndPerspective-rackFocus

  try await engine.captureGuide(page, label: "hero")

  // highlight-depthAndPerspective-cameraView
  // The canvas draws depth, tilt and depth of field. The camera view also applies camera/z and the camera moves.
  try engine.editor.setSettingBool("page/showCameraView", value: true)
  // highlight-depthAndPerspective-cameraView

  // highlight-depthAndPerspective-errors
  do {
    try engine.block.setFloat(page, property: "camera/perspective", value: 0)
  } catch let error as EngineError {
    print(error.catalogCode == .blockPageCameraValueInvalid) // true: the perspective is at least 1
  }
  do {
    try engine.block.setFloat(page, property: "transform/z", value: 100)
  } catch let error as EngineError {
    print(error.catalogCode == .blockTypeCannotHaveDepth) // true: pages and groups have no depth
  }
  try engine.block.setTransformLocked(card, locked: true)
  do {
    try engine.block.setFloat(card, property: "transform/z", value: 0)
  } catch let error as EngineError {
    print(error.catalogCode == .blockTransformLockedDepth) // true: a locked transform keeps its depth
  }
  try engine.block.setTransformLocked(card, locked: false)
  // highlight-depthAndPerspective-errors

  // highlight-depthAndPerspective-exportVideo
  // An export always draws the page through its camera, with depth
  let stream = try await engine.block.exportVideo(page, mimeType: .mp4)
  for try await event in stream {
    if case let .finished(video: video) = event {
      try video.write(to: FileManager.default.temporaryDirectory.appendingPathComponent("depth-and-perspective.mp4"))
    }
  }
  // highlight-depthAndPerspective-exportVideo
}
