// highlight-size-constraints
import Foundation
import IMGLYEngine

@MainActor
func sizeConstraints(engine: Engine) async throws {
  // highlight-size-constraint-setup
  let scene = try engine.scene.create()

  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 800)
  try engine.block.setHeight(page, value: 600)
  try engine.block.appendChild(to: scene, child: page)

  let logo = try engine.block.create(.graphic)
  try engine.block.setShape(logo, shape: engine.block.createShape(.rect))
  try engine.block.setFill(logo, fill: engine.block.createFill(.color))
  try engine.block.setWidth(logo, value: 200)
  try engine.block.setHeight(logo, value: 100)
  try engine.block.appendChild(to: page, child: logo)
  // highlight-size-constraint-setup

  // highlight-size-constraint-set
  // Keep the logo between 100 and 400 units wide, and at least 50 units high.
  try engine.editor.setSizeConstraint(logo, constraint: SizeConstraint(minWidth: 100, maxWidth: 400, minHeight: 50))
  // highlight-size-constraint-set

  // highlight-size-constraint-read
  // Read the range of the block. It is nil when the block has none.
  let constraint = try engine.editor.getSizeConstraint(logo)
  // highlight-size-constraint-read

  // highlight-size-constraint-remove
  // Remove the range, so user interactions can give the block any size.
  try engine.editor.removeSizeConstraint(logo)
  // highlight-size-constraint-remove

  _ = constraint
}

// highlight-size-constraints
