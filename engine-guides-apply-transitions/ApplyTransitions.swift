import Foundation
import IMGLYEngine

@MainActor
func applyTransitions(engine: Engine) async throws {
  // highlight-applyTransitions-createScene
  let scene = try engine.scene.create()
  try engine.block.setEnum(scene, property: "scene/mode", value: "Video")

  let page = try engine.block.create(.page)
  try engine.block.appendChild(to: scene, child: page)
  try engine.block.setWidth(page, value: 1280)
  try engine.block.setHeight(page, value: 720)
  try engine.block.setDuration(page, duration: 16)

  let track = try engine.block.create(.track)
  try engine.block.appendChild(to: page, child: track)
  // highlight-applyTransitions-createScene

  let baseURL = try engine.guidesBaseURL
  let videoURLs = [
    "ly.img.video/videos/pexels-drone-footage-of-a-surfer-barrelling-a-wave-12715991.mp4",
    "ly.img.video/videos/pexels-tony-schnagl-5528015.mp4",
    "ly.img.video/videos/pexels-taryn-elliott-8713114.mp4",
    "ly.img.video/videos/pexels-taryn-elliott-7108801.mp4",
  ].map { baseURL.appendingPathComponent($0) }

  // highlight-applyTransitions-createClips
  var clips = [DesignBlockID]()
  for (index, videoURL) in videoURLs.enumerated() {
    let clip = try await makeTransitionClip(engine: engine, videoURL: videoURL, width: 1280, height: 720)
    try engine.block.appendChild(to: track, child: clip)
    try engine.block.setDuration(clip, duration: 4)
    try engine.block.setTimeOffset(clip, offset: Double(index) * 4)
    clips.append(clip)
  }
  try engine.block.fillParent(track)

  let clipA = clips[0]
  let clipB = clips[1]
  let clipC = clips[2]
  // highlight-applyTransitions-createClips

  try engine.block.setPlaybackTime(page, time: 3.5)
  try await engine.captureGuide(page, label: "before-transition")

  // highlight-applyTransitions-checkSupport
  let clipsSupportTransitions = try engine.block.supportsTransition(clipA)
    && engine.block.supportsTransition(clipB)
  print("Clips support transitions: \(clipsSupportTransitions)")
  // highlight-applyTransitions-checkSupport

  // highlight-applyTransitions-createTransition
  let crossFade = try engine.block.createTransition(.crossFade)
  try engine.block.setDuration(crossFade, duration: 1)
  // highlight-applyTransitions-createTransition

  // highlight-applyTransitions-setTransition
  try engine.block.setTransition(clipA, transition: crossFade)
  // highlight-applyTransitions-setTransition

  // highlight-applyTransitions-timelineReflow
  let incomingClipOffset = try engine.block.getTimeOffset(clipB)
  print("Clip B now starts at \(incomingClipOffset)s (was 4)")
  // highlight-applyTransitions-timelineReflow

  // highlight-applyTransitions-configureProperties
  let push = try engine.block.createTransition(.push)
  try engine.block.setDuration(push, duration: 1)
  try engine.block.setTransition(clipB, transition: push)

  let pushProperties = try engine.block.findAllProperties(push)
  print("Push properties: \(pushProperties)")

  try engine.block.setEnum(push, property: "transition/push/direction", value: "Left")
  // highlight-applyTransitions-configureProperties

  // highlight-applyTransitions-morph
  try engine.block.setBool(push, property: "transition/push/morph", value: true)
  // highlight-applyTransitions-morph

  try engine.block.setPlaybackTime(page, time: 6.5)
  try await engine.captureGuide(page, label: "after-push")

  // highlight-applyTransitions-getTransition
  let assigned = try engine.block.getTransition(clipA)
  if engine.block.isValid(assigned) {
    print("Clip A transitions with: \(try engine.block.getType(assigned))")
  }
  // highlight-applyTransitions-getTransition

  // highlight-applyTransitions-removeTransition
  let fadeToBlack = try engine.block.createTransition(.fadeToBlack)
  try engine.block.setDuration(fadeToBlack, duration: 1)
  try engine.block.setTransition(clipC, transition: fadeToBlack)

  try engine.block.removeTransition(clipC)
  print("Detached transition is still valid: \(engine.block.isValid(fadeToBlack))")
  try engine.block.destroy(fadeToBlack)

  let colorWipe = try engine.block.createTransition(.colorWipe)
  try engine.block.setDuration(colorWipe, duration: 1)
  try engine.block.setTransition(clipC, transition: colorWipe)
  try engine.block.setEnum(colorWipe, property: "transition/color-wipe/direction", value: "Up")
  try engine.block.setColor(
    colorWipe,
    property: "transition/color-wipe/color",
    color: .rgba(r: 1, g: 1, b: 1, a: 1),
  )
  // highlight-applyTransitions-removeTransition

  // Just before the midpoint of the [9, 10] window: the wipe color covers the frame completely at
  // the midpoint, so park slightly earlier to catch the band partway across.
  try engine.block.setPlaybackTime(page, time: 9.45)
  try await engine.captureGuide(page, label: "after-color-wipe")

  // Fit the page to the reflowed sequence, then park the playhead inside the first overlap window
  // so the cross-fade blend is the frame the hero shows.
  if let lastClip = clips.last {
    let end = try engine.block.getTimeOffset(lastClip) + engine.block.getDuration(lastClip)
    try engine.block.setDuration(page, duration: end)
  }
  try engine.block.setPlaybackTime(page, time: 3.5)
  try await engine.captureGuide(page, label: "hero")

  // highlight-applyTransitions-addPreset
  // A preset names its transition type in meta "type". The values in payload.properties are written to
  // the transition on each apply.
  try engine.asset.addAsset(to: "ly.img.transitions", asset: AssetDefinition(
    id: "example.push-up",
    meta: ["type": "push"],
    payload: AssetPayload(properties: [
      .enum(
        property: "transition/push/direction",
        value: "Up",
        defaultValue: "Up",
        options: ["Left", "Right", "Up", "Down"],
      ),
    ]),
    label: ["en": "Push Up"],
  ))
  // highlight-applyTransitions-addPreset

  // highlight-applyTransitions-shaderPreset
  // A custom-shader preset carries its program as JSON in meta "shaderProgram". The preset ID is the program ID.
  let source = """
  void mainImage(out vec4 color, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    float edge = (uv.x + uv.y) * 0.5;
    float front = iProgress * (1.0 + 2.0 * softness) - softness;
    float amount = smoothstep(edge - softness, edge + softness, front);
    color = mix(texture(iChannel0, uv), texture(iChannel1, uv), amount);
  }
  """
  let program: [String: Any] = [
    "passes": [[
      "name": "Image",
      "source": source,
      "channels": [["source": "transition-outgoing"], ["source": "transition-incoming"]],
    ] as [String: Any]],
    "parameters": [[
      "name": "softness",
      "type": "float",
      "label": ["en": "Softness"],
      "defaultValue": 0.1,
      "minimum": 0.01,
      "maximum": 0.5,
    ] as [String: Any]],
  ]
  let diagonalWipe = try String(bytes: JSONSerialization.data(withJSONObject: program), encoding: .utf8) ?? ""
  try engine.asset.addAsset(to: "ly.img.transitions", asset: AssetDefinition(
    id: "example.diagonal-wipe",
    meta: ["type": "custom-shader", "shaderProgram": diagonalWipe],
    payload: AssetPayload(properties: [
      .float(
        property: "transition/custom-shader/parameter/float/softness",
        value: 0.25,
        defaultValue: 0.25,
        min: 0.01,
        max: 0.5,
        step: 0.01,
      ),
    ]),
    label: ["en": "Diagonal Wipe"],
  ))
  // highlight-applyTransitions-shaderPreset

  // highlight-applyTransitions-applyPreset
  // Applying a preset to a clip replaces its transition. The first apply of a custom-shader preset registers its
  // program in the scene.
  if let preset = try await engine.asset.fetchAsset(sourceID: "ly.img.transitions", assetID: "example.diagonal-wipe") {
    try await engine.asset.applyToBlock(sourceID: "ly.img.transitions", assetResult: preset, block: clipB)
  }
  let presetTransition = try engine.block.getTransition(clipB)
  let softness = try engine.block.getFloat(
    presetTransition,
    property: "transition/custom-shader/parameter/float/softness",
  )
  print("Clip B runs \(try engine.block.getType(presetTransition)) with softness \(softness)")
  // highlight-applyTransitions-applyPreset

  // highlight-applyTransitions-removePreset
  // Removing a preset hides it from the library. Transitions that were created from it stay on their clips.
  try engine.asset.removeAsset(from: "ly.img.transitions", assetID: "example.push-up")
  // highlight-applyTransitions-removePreset
}

// highlight-applyTransitions-loadPresets
// The engine starts ly.img.transitions empty. Its default presets are in the asset folder, so load them into the
// source before you list or apply them.
@MainActor
func loadDefaultTransitionPresets(engine: Engine) async throws {
  let basePath = try engine.editor.getSettingString("basePath")
  guard let baseURL = URL(string: basePath) else { return }
  try await engine.asset.addLocalAssetSourceFromJSON(
    baseURL.appendingPathComponent("ly.img.transitions").appendingPathComponent("content.json"),
  )
}

// highlight-applyTransitions-loadPresets

// highlight-applyTransitions-clipHelper
@MainActor
private func makeTransitionClip(
  engine: Engine,
  videoURL: URL,
  width: Float,
  height: Float,
) async throws -> DesignBlockID {
  let clip = try engine.block.create(.graphic)
  try engine.block.setShape(clip, shape: engine.block.createShape(.rect))
  try engine.block.setWidth(clip, value: width)
  try engine.block.setHeight(clip, value: height)

  let videoFill = try engine.block.createFill(.video)
  try engine.block.setURL(videoFill, property: "fill/video/fileURI", value: videoURL)
  try engine.block.setFill(clip, fill: videoFill)
  try engine.block.setContentFillMode(clip, mode: .cover)
  try await engine.block.forceLoadAVResource(videoFill)

  return clip
}

// highlight-applyTransitions-clipHelper
