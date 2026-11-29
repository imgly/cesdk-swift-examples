import Foundation
import IMGLYEngine

@MainActor
func pageCamera(engine: Engine) async throws {
  let baseURL = try engine.guidesBaseURL
  let scene = try engine.scene.create(designUnit: .px)
  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 1920)
  try engine.block.setHeight(page, value: 1080)
  try engine.block.appendChild(to: scene, child: page)
  try engine.block.setDuration(page, duration: 6)

  // An image that fills the page, so the camera has content to show
  let image = try engine.block.create(.graphic)
  try engine.block.setShape(image, shape: engine.block.createShape(.rect))
  let imageFill = try engine.block.createFill(.image)
  try engine.block.setURL(
    imageFill,
    property: "fill/image/imageFileURI",
    value: baseURL.appendingPathComponent("ly.img.image/images/sample_1.jpg"),
  )
  try engine.block.setFill(image, fill: imageFill)
  try engine.block.setWidth(image, value: 1920)
  try engine.block.setHeight(image, value: 1080)
  try engine.block.setContentFillMode(image, mode: .cover)
  try engine.block.appendChild(to: page, child: image)
  try engine.block.setDuration(image, duration: 6)

  // highlight-pageCamera-staticCamera
  // The camera centres on a point 200 units right of the page centre,
  // magnified 1.5 times and turned by 0.1 radians.
  try engine.block.setFloat(page, property: "camera/offset/x", value: 200)
  try engine.block.setFloat(page, property: "camera/offset/y", value: 0)
  try engine.block.setFloat(page, property: "camera/zoom", value: 1.5)
  try engine.block.setFloat(page, property: "camera/rotation", value: 0.1)
  print(try engine.block.getFloat(page, property: "camera/zoom")) // 1.5

  // Back to the default camera, which shows the page as it is
  try engine.block.setFloat(page, property: "camera/offset/x", value: 0)
  try engine.block.setFloat(page, property: "camera/zoom", value: 1)
  try engine.block.setFloat(page, property: "camera/rotation", value: 0)
  // highlight-pageCamera-staticCamera

  // highlight-pageCamera-pushIn
  // Keyframe times run from 0 to 1 over the page duration of 6 seconds,
  // so 0.5 is at 3 seconds. The zoom goes from 1 to 2.
  try engine.block.setKeyframes(page, property: "camera/zoom", keyframes: [
    Keyframe(time: 0, value: .float(1)),
    Keyframe(time: 0.5, value: .float(2)),
  ])
  // highlight-pageCamera-pushIn

  // highlight-pageCamera-pan
  // After the push-in, the camera pans 400 units to the right
  try engine.block.setKeyframes(page, property: "camera/offset/x", keyframes: [
    Keyframe(time: 0.5, value: .float(0)),
    Keyframe(time: 1, value: .float(400)),
  ])
  // highlight-pageCamera-pan

  // highlight-pageCamera-cameraView
  // Draw the canvas through the camera. With false, the canvas shows the
  // content without the camera moves, with a dashed outline of what the camera sees.
  try engine.editor.setSettingBool("page/showCameraView", value: true)
  // highlight-pageCamera-cameraView

  // highlight-pageCamera-errors
  do {
    try engine.block.setFloat(page, property: "camera/zoom", value: 0)
  } catch let error as EngineError {
    print(error.catalogCode == .blockPageCameraValueInvalid) // true
  }
  // highlight-pageCamera-errors

  // highlight-pageCamera-exportVideo
  // An export always draws the page through its camera
  let stream = try await engine.block.exportVideo(page, mimeType: .mp4)
  for try await event in stream {
    if case let .finished(video: video) = event {
      try video.write(to: FileManager.default.temporaryDirectory.appendingPathComponent("page-camera.mp4"))
    }
  }
  // highlight-pageCamera-exportVideo
}
