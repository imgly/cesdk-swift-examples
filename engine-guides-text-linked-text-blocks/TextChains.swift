import Foundation
import IMGLYEngine

@MainActor
func textChains(engine: Engine) async throws {
  let scene = try engine.scene.create(designUnit: .px)
  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 800)
  try engine.block.setHeight(page, value: 600)
  try engine.block.appendChild(to: scene, child: page)

  // highlight-textChains-createStory
  func addFrame(x: Float, y: Float, width: Float, height: Float) throws -> DesignBlockID {
    let block = try engine.block.create(.text)
    try engine.block.appendChild(to: page, child: block)
    try engine.block.setWidthMode(block, mode: .absolute)
    try engine.block.setHeightMode(block, mode: .absolute)
    try engine.block.setWidth(block, value: width)
    try engine.block.setHeight(block, value: height)
    try engine.block.setPositionX(block, value: x)
    try engine.block.setPositionY(block, value: y)
    try engine.block.replaceText(block, text: "")
    return block
  }

  let paragraph = "Linked text blocks let one text run through several text blocks. "
    + "When a block is full, the text continues in the next linked block."
  let story = Array(repeating: paragraph, count: 30).joined(separator: "\n")
  let first = try addFrame(x: 40, y: 40, width: 340, height: 250)
  try engine.block.replaceText(first, text: story)
  try engine.block.setTextFontSize(first, fontSize: 12)
  // highlight-textChains-createStory

  // highlight-textChains-link
  let second = try addFrame(x: 420, y: 40, width: 340, height: 250)
  try engine.block.linkTextBlocks(previous: first, block: second)
  // highlight-textChains-link

  // highlight-textChains-createLinkedBlock
  let third = try addFrame(x: 40, y: 330, width: 340, height: 220)
  let fourth = try addFrame(x: 420, y: 330, width: 340, height: 220)
  try engine.block.linkTextBlocks(previous: second, block: third)
  try engine.block.linkTextBlocks(previous: third, block: fourth)
  // highlight-textChains-createLinkedBlock

  try await engine.block.forceLoadResources([first, second, third, fourth])

  // highlight-textChains-readChain
  let chain = try engine.block.getLinkedTextBlocks(fourth)
  let wholeStory = try engine.block.getString(chain[0], property: "text/text")
  print("Blocks in reading order:", chain, "text length:", wholeStory.count)
  // highlight-textChains-readChain

  // highlight-textChains-overset
  let overset = try engine.block.getTextOversetLength(fourth)
  print("Characters that do not fit:", overset)
  // highlight-textChains-overset

  // highlight-textChains-unlink
  try engine.block.unlinkTextBlockAfter(third)
  print("Linked blocks after the unlink:", try engine.block.getLinkedTextBlocks(first))
  try engine.block.unlinkTextBlockAfter(first)
  print("Linked blocks of the first block at the end:", try engine.block.getLinkedTextBlocks(first))
  // highlight-textChains-unlink

  // highlight-textChains-scope
  try engine.block.setScopeEnabled(first, key: "text/link", enabled: false)
  print("Can change the links:", try engine.block.isScopeEnabled(first, key: "text/link"))
  try engine.block.setScopeEnabled(first, key: "text/link", enabled: true)
  // highlight-textChains-scope

  // highlight-textChains-controls
  try engine.editor.setSettingBool("linkedText/showControls", value: true)
  try engine.editor.setSettingColor("textOversetColor", color: .rgba(r: 0.8, g: 0.1, b: 0.2, a: 1.0))
  // highlight-textChains-controls

  // highlight-textChains-migration
  let canTurnOffClipping = try engine.block.getLinkedTextBlocks(fourth).last == fourth
  print("Clipping can change on the last block:", canTurnOffClipping)

  switch engine.editor.getCursorType() {
  case .link:
    print("A click links a text block.")
  case .pointer:
    print("A click presses a button.")
  default:
    print("Another cursor.")
  }
  // highlight-textChains-migration
}
