import Foundation
import IMGLYEngine

@MainActor
func setZoomLevel(engine: Engine) async throws {
  let scene = try engine.scene.create()
  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 800)
  try engine.block.setHeight(page, value: 600)
  try engine.block.appendChild(to: scene, child: page)

  let graphic = try engine.block.create(.graphic)
  try engine.block.setShape(graphic, shape: try engine.block.createShape(.rect))
  try engine.block.setFill(graphic, fill: try engine.block.createFill(.color))
  try engine.block.setWidth(graphic, value: 300)
  try engine.block.setHeight(graphic, value: 300)
  try engine.block.appendChild(to: page, child: graphic)

  // highlight-setZoomLevel-getSet
  try engine.scene.setZoom(1.0)

  let currentZoom = try engine.scene.getZoom()
  try engine.scene.setZoom(0.5 * currentZoom)
  // highlight-setZoomLevel-getSet

  // highlight-setZoomLevel-zoomToBlock
  try await engine.scene.zoom(
    to: page,
    paddingLeft: 20,
    paddingTop: 20,
    paddingRight: 20,
    paddingBottom: 20,
  )

  try engine.scene.immediateZoom(
    to: page,
    paddingLeft: 20,
    paddingTop: 20,
    paddingRight: 20,
    paddingBottom: 20,
    forceUpdate: true,
  )
  // highlight-setZoomLevel-zoomToBlock

  // highlight-setZoomLevel-autoFitBlocks
  try engine.scene.enableZoomAutoFit(
    try engine.scene.getPages(),
    axis: .horizontal,
    paddingLeft: 20,
    paddingRight: 20,
  )
  // highlight-setZoomLevel-autoFitBlocks

  // highlight-setZoomLevel-autoFit
  try engine.scene.enableZoomAutoFit(
    page,
    axis: .both,
    paddingLeft: 20,
    paddingTop: 20,
    paddingRight: 20,
    paddingBottom: 20,
  )
  // highlight-setZoomLevel-autoFit

  // highlight-setZoomLevel-disableAutoFit
  let autoFitEnabled = try engine.scene.isZoomAutoFitEnabled(page)
  print("Auto-fit enabled: \(autoFitEnabled)")

  try engine.scene.disableZoomAutoFit(page)
  // highlight-setZoomLevel-disableAutoFit

  // highlight-setZoomLevel-zoomClamping
  try engine.scene.setCameraZoomClamp(
    scene,
    clamp: CameraZoomClamp(blocks: [page], minZoomLimit: 0.125, maxZoomLimit: 8.0),
  )

  let zoomClamp = try engine.scene.getCameraZoomClamp(scene)
  print("Zoom clamp: \(String(describing: zoomClamp))")

  try engine.scene.setCameraZoomClamp(scene, clamp: nil)
  // highlight-setZoomLevel-zoomClamping

  // highlight-setZoomLevel-positionClamping
  try engine.scene.setCameraPositionClamp(
    scene,
    clamp: CameraPositionClamp(
      blocks: [scene],
      padding: SafeAreaInsets(left: 10, top: 10, right: 10, bottom: 10),
    ),
  )

  let positionClamp = try engine.scene.getCameraPositionClamp(scene)
  print("Position clamp: \(String(describing: positionClamp))")

  try engine.scene.setCameraPositionClamp(scene, clamp: nil)
  // highlight-setZoomLevel-positionClamping

  // highlight-setZoomLevel-cameraPosition
  let cameraPosition = try engine.scene.getCameraPosition(scene)
  print("Camera position: \(cameraPosition)")

  try engine.scene.setCameraPosition(scene, position: CGPoint(x: 400, y: 300))
  // highlight-setZoomLevel-cameraPosition

  // highlight-setZoomLevel-setCameraView
  let result = try await engine.scene.setCameraView(
    scene,
    target: CameraTarget(centerOn: page, zoomLevel: 1.5),
  )
  print("Camera move: \(result)")
  // highlight-setZoomLevel-setCameraView

  // highlight-setZoomLevel-getCameraState
  let camera = try engine.scene.getCameraState(scene)
  print("Scale: \(camera.scale), translation: \(camera.translation)")
  let scrollableRect = try engine.scene.getScrollableRect(scene)
  print("Scrollable rect: \(String(describing: scrollableRect))")
  // highlight-setZoomLevel-getCameraState

  // highlight-setZoomLevel-visibleRect
  let visibleRect = try engine.scene.getVisibleRect(scene)
  print("Visible rect: \(visibleRect)")
  // highlight-setZoomLevel-visibleRect

  // highlight-setZoomLevel-viewportConversion
  let scenePoint = try engine.scene.viewportToScene(scene, point: CGPoint(x: 100, y: 100))
  let viewportPoint = try engine.scene.sceneToViewport(scene, point: scenePoint)
  print("Scene point: \(scenePoint), viewport point: \(viewportPoint)")
  // highlight-setZoomLevel-viewportConversion

  // highlight-setZoomLevel-zoomToBlocks
  try await engine.scene.zoom(
    to: [page, graphic],
    paddingLeft: 20,
    paddingTop: 20,
    paddingRight: 20,
    paddingBottom: 20,
  )
  // highlight-setZoomLevel-zoomToBlocks

  // highlight-setZoomLevel-safeArea
  try engine.editor.setSafeAreaInsets(right: 80)

  let safeAreaInsets = engine.editor.getSafeAreaInsets()
  print("Safe area insets: \(safeAreaInsets)")

  try engine.editor.setSafeAreaInsets(left: 0, top: 0, right: 0, bottom: 0)
  // highlight-setZoomLevel-safeArea

  // highlight-setZoomLevel-subscribe
  let cameraTask = Task {
    for await camera in engine.scene.onCameraChanged {
      print("Zoom level: \(camera.zoomLevel), visible rect: \(camera.visibleRect)")
    }
  }

  try engine.scene.setZoom(2.0)
  cameraTask.cancel()
  // highlight-setZoomLevel-subscribe
}
