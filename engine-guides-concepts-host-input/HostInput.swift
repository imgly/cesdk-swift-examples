import CoreGraphics
import Foundation
import IMGLYEngine

@MainActor
func hostInput(engine: Engine) async throws {
  // Demo scaffolding: a design scene with an image and a text.
  let scene = try engine.scene.create()
  let page = try engine.block.create(.page)
  try engine.block.appendChild(to: scene, child: page)
  try engine.block.setWidth(page, value: 800)
  try engine.block.setHeight(page, value: 600)

  let baseURL = try engine.guidesBaseURL
  let imageBlock = try engine.block.create(.graphic)
  try engine.block.appendChild(to: page, child: imageBlock)
  try engine.block.setShape(imageBlock, shape: engine.block.createShape(.rect))
  try engine.block.setWidth(imageBlock, value: 350)
  try engine.block.setHeight(imageBlock, value: 250)
  try engine.block.setPositionX(imageBlock, value: 50)
  try engine.block.setPositionY(imageBlock, value: 175)
  let imageFill = try engine.block.createFill(.image)
  try engine.block.setURL(
    imageFill,
    property: "fill/image/imageFileURI",
    value: baseURL.appendingPathComponent("ly.img.image/images/sample_1.jpg"),
  )
  try engine.block.setFill(imageBlock, fill: imageFill)

  let textBlock = try engine.block.create(.text)
  try engine.block.appendChild(to: page, child: textBlock)
  try engine.block.replaceText(textBlock, text: "Hello world")
  try engine.block.setTextFontSize(textBlock, fontSize: 48)
  try engine.block.setWidthMode(textBlock, mode: .auto)
  try engine.block.setHeightMode(textBlock, mode: .auto)
  try engine.block.setPositionX(textBlock, value: 450)
  try engine.block.setPositionY(textBlock, value: 275)

  try await engine.scene.zoom(to: page, paddingLeft: 10, paddingTop: 10, paddingRight: 10, paddingBottom: 10)

  // highlight-hostInput-screenSpace
  // Screen points are in points from the top left of the engine's view.
  let imageBox = try engine.block.getScreenSpaceBoundingBox(containing: [imageBlock])
  let imageCenter = CGPoint(x: imageBox.midX, y: imageBox.midY)
  // highlight-hostInput-screenSpace

  // highlight-hostInput-convert
  // Converts between screen points and design units of the scene.
  let scenePoint = try engine.scene.viewportToScene(page, point: imageCenter)
  let screenPoint = try engine.scene.sceneToViewport(page, point: scenePoint)
  print("Image center in the scene:", scenePoint, "on the screen:", screenPoint)
  // highlight-hostInput-convert
  // The image spans x 50...400 and y 175...425, so its center is (225, 300).
  assert(abs(scenePoint.x - 225) < 350 * 0.01 && abs(scenePoint.y - 300) < 250 * 0.01)
  assert(abs(screenPoint.x - imageCenter.x) < imageBox.width * 0.01)

  // highlight-hostInput-findBlocks
  // The front-most block comes first, and the page is part of the list.
  let hits = try engine.block.findBlocksAtScreenPoint(imageCenter)
  print("Blocks under the point:", hits)
  // highlight-hostInput-findBlocks

  // highlight-hostInput-hover
  try engine.block.setHovered(imageBlock, hovered: true)
  print("Image hovered:", try engine.block.isHovered(imageBlock))
  try engine.block.setHovered(imageBlock, hovered: false)
  // highlight-hostInput-hover

  // highlight-hostInput-move
  // Interactions act on the selection, so select the block first.
  try engine.block.select(imageBlock)
  try engine.editor.beginInteraction(.move, at: imageCenter)
  try engine.editor.updateInteraction(to: CGPoint(
    x: imageCenter.x + imageBox.width * 0.1,
    y: imageCenter.y + imageBox.height * 0.05,
  ))
  try engine.editor.commitInteraction()
  // highlight-hostInput-move

  // highlight-hostInput-resize
  // The handle position (1, 1) is the bottom-right handle.
  let box = try engine.block.getScreenSpaceBoundingBox(containing: [imageBlock])
  let corner = CGPoint(x: box.maxX, y: box.maxY)
  try engine.editor.beginInteraction(.resize, handle: CGPoint(x: 1, y: 1), at: corner)
  try engine.editor.updateInteraction(to: CGPoint(x: corner.x - box.width * 0.1, y: corner.y - box.height * 0.1))
  try engine.editor.commitInteraction()
  // highlight-hostInput-resize

  // highlight-hostInput-scale
  // The factor is the pointer's distance from the block center, divided by that distance at the press.
  let scaleBox = try engine.block.getScreenSpaceBoundingBox(containing: [imageBlock])
  let scaleStart = CGPoint(x: scaleBox.maxX, y: scaleBox.midY)
  try engine.editor.beginInteraction(.scale, at: scaleStart)
  try engine.editor.updateInteraction(to: CGPoint(x: scaleStart.x + scaleBox.width * 0.1, y: scaleStart.y))
  try engine.editor.commitInteraction()
  // highlight-hostInput-scale

  // highlight-hostInput-cancel
  let rotateBox = try engine.block.getScreenSpaceBoundingBox(containing: [imageBlock])
  let rotateStart = CGPoint(x: rotateBox.maxX, y: rotateBox.minY)
  try engine.editor.beginInteraction(.rotate, at: rotateStart)
  try engine.editor.updateInteraction(to: CGPoint(
    x: rotateStart.x + rotateBox.width * 0.1,
    y: rotateStart.y + rotateBox.height * 0.2,
  ))
  if try engine.editor.isInteractionActive() {
    // Reverts the rotation and adds no undo step.
    try engine.editor.cancelInteraction()
  }
  // highlight-hostInput-cancel

  // highlight-hostInput-modifiers
  // Control turns snapping off for this update, as the held key does.
  let moveBox = try engine.block.getScreenSpaceBoundingBox(containing: [imageBlock])
  let moveStart = CGPoint(x: moveBox.midX, y: moveBox.midY)
  try engine.editor.beginInteraction(.move, at: moveStart)
  try engine.editor.updateInteraction(
    to: CGPoint(x: moveStart.x + moveBox.width * 0.01, y: moveStart.y),
    modifiers: InteractionModifiers(control: true),
  )
  try engine.editor.commitInteraction()
  // highlight-hostInput-modifiers

  // highlight-hostInput-crop
  engine.editor.setEditMode(.crop)
  let cropBox = try engine.block.getScreenSpaceBoundingBox(containing: [imageBlock])
  let cropEdge = CGPoint(x: cropBox.maxX, y: cropBox.midY)
  try engine.editor.beginInteraction(.cropResize, handle: CGPoint(x: 1, y: 0.5), at: cropEdge)
  try engine.editor.updateInteraction(to: CGPoint(x: cropEdge.x - cropBox.width * 0.15, y: cropEdge.y))
  try engine.editor.commitInteraction()
  engine.editor.setEditMode(.transform)
  // highlight-hostInput-crop

  // highlight-hostInput-pointerType
  // Touch input gets larger hit areas, touch thresholds and no hover.
  try engine.editor.setPointerType(.touch)
  print("Pointer type:", try engine.editor.getPointerType())
  // highlight-hostInput-pointerType
  let pointerIsTouch = try engine.editor.getPointerType() == .touch
  assert(pointerIsTouch)

  // highlight-hostInput-findInteraction
  // Asks what a press at the point starts, then starts exactly that.
  let pressBox = try engine.block.getScreenSpaceBoundingBox(containing: [imageBlock])
  let press = CGPoint(x: pressBox.midX, y: pressBox.midY)
  let target = try engine.editor.findInteractionAtScreenPoint(press)
  print("A press starts:", target.kind)
  try engine.editor.beginInteraction(target.kind, handle: target.handle, at: press)
  try engine.editor.updateInteraction(to: CGPoint(x: press.x + pressBox.width * 0.1, y: press.y))
  try engine.editor.commitInteraction()
  // highlight-hostInput-findInteraction

  // highlight-hostInput-gesture
  // The engine decides what the press does, as for a finger on the canvas.
  try engine.editor.beginInteraction(.gesture, at: press)
  // The second finger: the centroid, the scale and the turn in radians since this two-finger part began.
  try engine.editor.updateGestureInteraction(at: press, scale: 1.2, rotation: .pi / 12)
  try engine.editor.updateGestureInteraction(at: CGPoint(x: press.x + 10, y: press.y), scale: 1.4, rotation: .pi / 6)
  try engine.editor.commitInteraction()
  // highlight-hostInput-gesture

  // highlight-hostInput-tap
  // Selects as a tap does and returns the selection afterwards.
  let selectedByTap = try engine.editor.tapAtScreenPoint(press)
  print("Selected by the tap:", selectedByTap)
  // highlight-hostInput-tap
  try engine.editor.setPointerType(.mouse)

  // highlight-hostInput-marquee
  let pageBox = try engine.block.getScreenSpaceBoundingBox(containing: [page])
  let selected = try engine.block.selectBlocksInScreenRect(pageBox.insetBy(
    dx: pageBox.width * 0.02,
    dy: pageBox.height * 0.02,
  ))
  print("Selected by the rectangle:", selected)
  // highlight-hostInput-marquee

  // highlight-hostInput-selectRect
  // A mouse press on the page background or the empty canvas starts a marquee drag.
  let dragBox = pageBox.insetBy(dx: pageBox.width * 0.02, dy: pageBox.height * 0.02)
  let dragStart = CGPoint(x: dragBox.minX, y: dragBox.minY)
  // A block under the press starts another kind, so the drag starts only where the engine reports a marquee.
  if try engine.editor.findInteractionAtScreenPoint(dragStart).kind == .selectRect {
    try engine.editor.beginInteraction(.selectRect, at: dragStart)
    try engine.editor.updateInteraction(to: CGPoint(x: dragBox.maxX, y: dragBox.maxY))
    try engine.editor.commitInteraction()
    print("Selected by the drag:", engine.block.findAllSelected())
  }
  // highlight-hostInput-selectRect

  // highlight-hostInput-clickCount
  // 1 is a single tap, 2 the second tap of a double tap, and so on.
  let clickTask = Task {
    for await click in engine.block.onClickedWithCount where click.clickCount == 2 {
      print("Double tap on block", click.id)
    }
  }
  let confirmedTask = Task {
    for await click in engine.block.onClickConfirmed {
      print(click.clickCount == 1 ? "Single tap on block" : "\(click.clickCount) taps on block", click.id)
    }
  }
  // highlight-hostInput-clickCount
  clickTask.cancel()
  confirmedTask.cancel()

  // highlight-hostInput-textCursor
  try engine.block.select(textBlock)
  engine.editor.setEditMode(.text)
  let textBox = try engine.block.getScreenSpaceBoundingBox(containing: [textBlock])
  // Places the cursor as a press on the text does.
  try engine.block.setTextCursorAtScreenPoint(CGPoint(x: textBox.maxX - textBox.width * 0.05, y: textBox.midY))
  // highlight-hostInput-textCursor

  // highlight-hostInput-textSelect
  // A double tap selects the word, a triple tap the line.
  let textStart = CGPoint(x: textBox.minX + textBox.width * 0.1, y: textBox.midY)
  try engine.block.selectTextWordAtScreenPoint(textStart)
  try engine.block.selectTextLineAtScreenPoint(textStart)
  // highlight-hostInput-textSelect

  // highlight-hostInput-textDrag
  // A drag over the edited text selects from the press to the pointer.
  try engine.editor.beginInteraction(.textSelect, at: CGPoint(x: textBox.minX + textBox.width * 0.02, y: textBox.midY))
  try engine.editor.updateInteraction(to: CGPoint(x: textBox.maxX - textBox.width * 0.02, y: textBox.midY))
  try engine.editor.commitInteraction()
  // highlight-hostInput-textDrag

  // highlight-hostInput-insertText
  // Replaces the selected text, as typing does.
  try engine.block.insertTextAtCursor("Hello CE.SDK")
  engine.editor.setEditMode(.transform)
  print("Text:", try engine.block.getString(textBlock, property: "text/text"))
  // highlight-hostInput-insertText

  // highlight-hostInput-errors
  do {
    // No interaction runs, so this throws an `EngineError` with `catalogCode == .editorInteractionNotActive`.
    try engine.editor.commitInteraction()
  } catch let error as EngineError where error.catalogCode == .editorInteractionNotActive {
    print("Expected error:", error)
  }

  try engine.block.select(imageBlock)
  let errorBox = try engine.block.getScreenSpaceBoundingBox(containing: [imageBlock])
  let errorPoint = CGPoint(x: errorBox.midX, y: errorBox.midY)
  try engine.editor.beginInteraction(.move, at: errorPoint)
  do {
    // Only a `.gesture` takes two fingers, so this throws with `catalogCode == .editorInteractionKindMismatch`.
    try engine.editor.updateGestureInteraction(at: errorPoint, scale: 1.5, rotation: 0)
  } catch let error as EngineError where error.catalogCode == .editorInteractionKindMismatch {
    print("Expected error:", error)
  }
  if try engine.editor.isInteractionActive() {
    try engine.editor.cancelInteraction()
  }
  // highlight-hostInput-errors
}
