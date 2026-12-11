import Foundation
import IMGLYEngine

@MainActor
func batchEngineCalls(engine: Engine) throws {
  // highlight-batchEngineCalls-createScene
  let scene = try engine.scene.create()
  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 800)
  try engine.block.setHeight(page, value: 600)
  try engine.block.appendChild(to: scene, child: page)
  // highlight-batchEngineCalls-createScene

  // highlight-batchEngineCalls-createBlocks
  let colors: [Color] = [
    .rgba(r: 0.9, g: 0.3, b: 0.3),
    .rgba(r: 0.9, g: 0.6, b: 0.2),
    .rgba(r: 0.3, g: 0.7, b: 0.4),
    .rgba(r: 0.2, g: 0.5, b: 0.9),
    .rgba(r: 0.6, g: 0.3, b: 0.8),
  ]
  let blockResults = try engine.batch { batch in
    colors.enumerated().map { index, color in
      let block = batch.block.create(.graphic)
      batch.block.setShape(block, shape: batch.block.createShape(.rect))
      let fill = batch.block.createFill(.color)
      batch.block.setColor(fill, property: "fill/color/value", color: color)
      batch.block.setFill(block, fill: fill)
      batch.block.setWidth(block, value: 120)
      batch.block.setHeight(block, value: 120)
      batch.block.setPositionX(block, value: 40 + Float(index) * 150)
      batch.block.setPositionY(block, value: 240)
      batch.block.appendChild(to: page, child: block)
      return block
    }
  }
  let blocks = blockResults.map(\.value)
  // highlight-batchEngineCalls-createBlocks

  // highlight-batchEngineCalls-readResults
  let (xResults, firstY) = try engine.batch { batch in
    (blocks.map { batch.block.getPositionX($0) }, batch.block.getPositionY(blocks[0]))
  }
  print("x positions:", xResults.map(\.value), "y of the first block:", firstY.value)
  // highlight-batchEngineCalls-readResults

  // highlight-batchEngineCalls-batchSettled
  let removed = try engine.block.create(.graphic)
  try engine.block.destroy(removed)
  let (opacity, removedOpacity) = try engine.batchSettled { batch in
    (batch.block.getOpacity(blocks[0]), batch.block.getOpacity(removed))
  }
  if case let .success(value) = opacity.result {
    print("Opacity:", value)
  }
  if case let .failure(error) = removedOpacity.result {
    print("The read of a destroyed block failed:", error)
  }
  // highlight-batchEngineCalls-batchSettled

  // highlight-batchEngineCalls-batchError
  do {
    try engine.batch { batch in
      batch.block.setOpacity(blocks[0], value: 0.5)
      _ = batch.block.getOpacity(removed)
      batch.block.setOpacity(blocks[1], value: 0.5)
    }
  } catch {
    // The first call ran, the third did not.
    print("The batch stopped:", error)
  }
  // highlight-batchEngineCalls-batchError

  // highlight-batchEngineCalls-oneUndoStep
  try engine.editor.addUndoStep()
  try engine.batch(oneUndoStep: true) { batch in
    for block in blocks {
      batch.block.setPositionY(block, value: 80)
    }
  }
  // The engine records the step at its next update. After that, one
  // engine.editor.undo() moves every block back.
  // highlight-batchEngineCalls-oneUndoStep
}
