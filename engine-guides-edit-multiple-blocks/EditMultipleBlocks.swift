import Foundation
import IMGLYEngine

@MainActor
func editMultipleBlocks(engine: Engine) async throws {
  let scene = try engine.scene.create(designUnit: .px)
  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 800)
  try engine.block.setHeight(page, value: 600)
  try engine.block.appendChild(to: scene, child: page)

  var fills: [DesignBlockID] = []
  func createRect(x: Float, color: Color) throws -> DesignBlockID {
    let block = try engine.block.create(.graphic)
    try engine.block.setShape(block, shape: engine.block.createShape(.rect))
    let fill = try engine.block.createFill(.color)
    try engine.block.setColor(fill, property: "fill/color/value", color: color)
    try engine.block.setFill(block, fill: fill)
    fills.append(fill)
    try engine.block.setWidth(block, value: 180)
    try engine.block.setHeight(block, value: 180)
    try engine.block.setPositionX(block, value: x)
    try engine.block.setPositionY(block, value: 150)
    try engine.block.appendChild(to: page, child: block)
    return block
  }
  let rects = try [
    createRect(x: 80, color: .rgba(r: 0.95, g: 0.3, b: 0.3, a: 1)),
    createRect(x: 310, color: .rgba(r: 0.3, g: 0.75, b: 0.45, a: 1)),
    createRect(x: 540, color: .rgba(r: 0.3, g: 0.45, b: 0.95, a: 1)),
  ]
  let text = try engine.block.create(.text)
  try engine.block.replaceText(text, text: "Edit them all at once")
  try engine.block.setPositionX(text, value: 80)
  try engine.block.setPositionY(text, value: 420)
  try engine.block.appendChild(to: page, child: text)

  // highlight-editMultipleBlocks-listCall
  // select() clears the selection, such as the page, then setSelected() adds.
  try engine.block.select(rects[0])
  for rect in rects {
    try engine.block.setSelected(rect, selected: true)
  }
  let selected = engine.block.findAllSelected()
  try engine.block.setOpacity(selected, value: 0.8)
  try engine.block.setFloat(selected, property: "rotation", value: Float.pi / 16)
  // highlight-editMultipleBlocks-listCall
  let allChanged = try rects.allSatisfy { try engine.block.getOpacity($0) == 0.8 }
  precondition(allChanged)

  // highlight-editMultipleBlocks-edgeCases
  try engine.block.setOpacity([], value: 0.2)
  try engine.block.setPositionY([rects[0], rects[0]], value: 160)
  // highlight-editMultipleBlocks-edgeCases

  // highlight-editMultipleBlocks-mixedValues
  let sameOpacity = try engine.block.hasSameValue(rects, property: "opacity")
  let sameFillColor = try engine.block.hasSameValue(fills, property: "fill/color/value")
  print("Same opacity: \(sameOpacity), same fill color: \(sameFillColor)") // true, false
  // highlight-editMultipleBlocks-mixedValues
  precondition(sameOpacity && !sameFillColor)

  // highlight-editMultipleBlocks-allOrNothing
  let textColorBefore = try engine.block.getTextColors(text).first
  do {
    try engine.block.setTextColor([text, rects[0]], color: .rgba(r: 1, g: 0, b: 0, a: 1))
  } catch let error as EngineError {
    print("Refused: \(String(describing: error.catalogCode?.rawValue))")
  }
  // highlight-editMultipleBlocks-allOrNothing
  let textColorAfter = try engine.block.getTextColors(text).first
  precondition(textColorAfter == textColorBefore)

  // highlight-editMultipleBlocks-filter
  try engine.editor.setSettingBool("debug/enforceScopesInAPIs", value: true)
  try engine.editor.setGlobalScope(key: "layer/opacity", value: .defer)
  try engine.block.setScopeEnabled(rects, key: "layer/opacity", enabled: true)
  try engine.block.setScopeEnabled(rects[1], key: "layer/opacity", enabled: false)
  let editable = try engine.block.findBlocksWithProperty(rects, property: "opacity")
  print("Editable: \(editable.count)") // 2
  try engine.block.setFloat(editable, property: "opacity", value: 1)
  // highlight-editMultipleBlocks-filter
  precondition(editable == [rects[0], rects[2]])
  try engine.editor.setSettingBool("debug/enforceScopesInAPIs", value: false)

  // highlight-editMultipleBlocks-duplicateDestroy
  let copies = try engine.block.duplicate([rects[0], rects[2]])
  try engine.block.destroy(copies)
  // highlight-editMultipleBlocks-duplicateDestroy
  precondition(copies.count == 2 && copies.allSatisfy { !engine.block.isValid($0) })

  // highlight-editMultipleBlocks-notSettable
  do {
    let playing = try engine.block.findBlocksWithProperty(rects, property: "playback/playing")
    print("Not reached: \(playing)")
  } catch let error as EngineError where error.catalogCode == .blockPropertyNotSettableForList {
    print("Set playback/playing on each block instead.")
  }
  // highlight-editMultipleBlocks-notSettable
}
