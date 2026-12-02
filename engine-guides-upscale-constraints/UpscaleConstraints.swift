// highlight-upscale-constraints
import Foundation
import IMGLYEngine

@MainActor
func upscaleConstraints(engine: Engine) async throws {
  // highlight-upscale-constraint-setup
  let scene = try engine.scene.create()

  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 800)
  try engine.block.setHeight(page, value: 600)
  try engine.block.appendChild(to: scene, child: page)

  let sticker = try engine.block.create(.graphic)
  try engine.block.setShape(sticker, shape: engine.block.createShape(.rect))
  let fill = try engine.block.createFill(.image)
  try engine.block.setString(
    fill,
    property: "fill/image/imageFileURI",
    value: "https://img.ly/static/ubq_samples/sample_1.jpg",
  )
  try engine.block.setFill(sticker, fill: fill)
  try engine.block.appendChild(to: page, child: sticker)
  // highlight-upscale-constraint-setup

  // highlight-upscale-constraint-scene-wide
  // Let every image in the scene grow to twice its source resolution.
  try engine.editor.setUpscaleConstraint(UpscaleConstraintRule(maxUpscale: 2))
  // highlight-upscale-constraint-scene-wide

  // highlight-upscale-constraint-per-block
  // Stop this sticker at its source resolution.
  try engine.editor.setUpscaleConstraint(UpscaleConstraintRule(maxUpscale: 1, scope: .block(sticker)))
  // highlight-upscale-constraint-per-block

  // highlight-upscale-constraint-read
  // Read the rule that holds for the block: its own, else the scene-wide default.
  // It is nil when no rule holds.
  let active = try engine.editor.getUpscaleConstraint(sticker)
  // highlight-upscale-constraint-read

  // highlight-upscale-constraint-remove
  // Remove the rule of the block, so it falls back to the scene-wide default. Use no
  // argument to remove the scene-wide default.
  try engine.editor.removeUpscaleConstraint(.block(sticker))
  try engine.editor.removeUpscaleConstraint()
  // highlight-upscale-constraint-remove

  _ = active
}

// highlight-upscale-constraints
