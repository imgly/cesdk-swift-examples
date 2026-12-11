import Foundation
import IMGLYEngine

struct CustomShadersGuideResult {
  let firstPNG: Data
  let repeatedPNG: Data
  let movie: Data
}

/// Renders a video scene with feedback, a group effect, a named video input and a backdrop.
@MainActor
func customShaders(engine: Engine) async throws -> CustomShadersGuideResult {
  let scene = try engine.scene.create(designUnit: .px)
  try engine.block.setEnum(scene, property: "scene/mode", value: "Video")
  let page = try engine.block.create(.page)
  try engine.block.appendChild(to: scene, child: page)
  try engine.block.setWidth(page, value: 512)
  try engine.block.setHeight(page, value: 320)
  try engine.block.setDuration(page, duration: 1)
  try engine.block.setClipped(page, clipped: true)

  try CustomShadersGuide.registerPrograms(engine: engine)
  let clockEffect = try CustomShadersGuide.makeClockBackground(engine: engine, page: page)
  let groupEffect = try CustomShadersGuide.makeBlurredGroup(engine: engine, page: page)
  let videoEffect = try await CustomShadersGuide.makeVideo(engine: engine, page: page)
  let glassEffect = try CustomShadersGuide.makeGlass(engine: engine, page: page)
  try CustomShadersGuide.inspectAndReplace(engine: engine, effect: videoEffect)

  let replay = try await CustomShadersGuide.replay(engine: engine, page: page)
  try await engine.captureGuide(data: replay.first, label: "hero", mimeType: .png)
  try await engine.captureGuide(data: replay.earlier, label: "earlier-clock", mimeType: .png)
  let movie = try await CustomShadersGuide.exportMovie(engine: engine, page: page)
  try CustomShadersGuide.removePrograms(
    engine: engine,
    effects: [clockEffect, groupEffect, videoEffect, glassEffect],
  )
  return CustomShadersGuideResult(firstPNG: replay.first, repeatedPNG: replay.repeated, movie: movie)
}

@MainActor
private enum CustomShadersGuide {
  // highlight-customShaders-register
  static func registerPrograms(engine: Engine) throws {
    let blur = CustomShaderProgramDefinition(passes: [
      CustomShaderPassDefinition(
        name: "blurX", source: CustomShadersSource.blurX,
        channels: [CustomShaderChannelDefinition(source: .effectInput)],
      ),
      CustomShaderPassDefinition(
        name: "Image", source: CustomShadersSource.blurY,
        channels: [CustomShaderChannelDefinition(source: .currentPass, name: "blurX")],
      ),
    ])
    try engine.block.registerCustomShaderProgram("guide/blur", definition: blur)
    try engine.block.registerCustomShaderProgram("guide/feedback", definition: feedbackProgram)
    try engine.block.registerCustomShaderProgram("guide/glass", definition: glassProgram)
  }

  // highlight-customShaders-register

  // highlight-customShaders-feedback
  static var feedbackProgram: CustomShaderProgramDefinition {
    CustomShaderProgramDefinition(passes: [
      CustomShaderPassDefinition(
        name: "BufferA", source: CustomShadersSource.feedback,
        channels: [CustomShaderChannelDefinition(source: .previousPass, name: "BufferA")],
      ),
      CustomShaderPassDefinition(
        name: "Image", source: CustomShadersSource.copy,
        channels: [CustomShaderChannelDefinition(source: .currentPass, name: "BufferA")],
      ),
    ])
  }

  // highlight-customShaders-feedback

  // highlight-customShaders-attach
  static func attach(engine: Engine, owner: DesignBlockID, program: String) throws -> DesignBlockID {
    let effect = try engine.block.createEffect(.customShader)
    try engine.block.setCustomShaderProgram(effect, id: program)
    try engine.block.setInt(effect, property: "effect/custom_shader/simulationWidth", value: 256)
    try engine.block.setInt(effect, property: "effect/custom_shader/simulationHeight", value: 160)
    try engine.block.setInt(effect, property: "effect/custom_shader/simulationRate", value: 30)
    try engine.block.setInt(effect, property: "effect/custom_shader/simulationSeed", value: 42)
    try engine.block.appendEffect(owner, effectID: effect)
    return effect
  }

  // highlight-customShaders-attach

  // highlight-customShaders-clocks
  static func makeClockBackground(engine: Engine, page: DesignBlockID) throws -> DesignBlockID {
    let background = try graphic(engine: engine, parent: page, x: 0, y: 0, width: 512, height: 320)
    let composition = try engine.block.group([background])
    try engine.block.setBool(composition, property: "group/composition", value: true)
    try engine.block.setTimeOffset(composition, offset: 0.125)
    try engine.block.setDuration(composition, duration: 1)
    try engine.block.setPlaybackSpeed(composition, speed: 2)
    try engine.block.setDuration(background, duration: 2)
    return try attach(engine: engine, owner: background, program: "guide/feedback")
  }

  // highlight-customShaders-clocks

  // highlight-customShaders-group
  static func makeBlurredGroup(engine: Engine, page: DesignBlockID) throws -> DesignBlockID {
    let first = try graphic(engine: engine, parent: page, x: 24, y: 24, width: 80, height: 80)
    let second = try graphic(engine: engine, parent: page, x: 88, y: 40, width: 80, height: 64)
    let fill = try engine.block.getFill(second)!
    try engine.block.setColor(fill, property: "fill/color/value", color: .rgba(r: 1, g: 0.3, b: 0.1, a: 1))
    let group = try engine.block.group([first, second])
    try engine.block.setBool(group, property: "group/effectsEnabled", value: true)
    return try attach(engine: engine, owner: group, program: "guide/blur")
  }

  // highlight-customShaders-group

  // highlight-customShaders-namedInput
  static func makeVideo(engine: Engine, page: DesignBlockID) async throws -> DesignBlockID {
    let owner = try graphic(engine: engine, parent: page, x: 264, y: 24, width: 224, height: 104)
    let video = try engine.block.createFill(.video)
    let baseURL = try engine.guidesBaseURL
    try engine.block.setURL(video, property: "fill/video/fileURI", value: baseURL.appendingPathComponent(
      "ly.img.video/videos/pexels-drone-footage-of-a-surfer-barrelling-a-wave-12715991.mp4",
    ))
    try engine.block.setFill(owner, fill: video)
    try await engine.block.forceLoadAVResource(video)

    let namedBlur = CustomShaderProgramDefinition(passes: [
      CustomShaderPassDefinition(name: "blurX", source: CustomShadersSource.blurX, channels: [
        CustomShaderChannelDefinition(source: .input, name: "media"),
      ]),
      CustomShaderPassDefinition(name: "Image", source: CustomShadersSource.blurY, channels: [
        CustomShaderChannelDefinition(source: .currentPass, name: "blurX"),
      ]),
    ])
    try engine.block.registerCustomShaderProgram("guide/named-blur", definition: namedBlur)
    let effect = try attach(engine: engine, owner: owner, program: "guide/named-blur")
    try engine.block.setCustomShaderInputs(effect, inputs: [CustomShaderInputBinding(name: "media", source: video)])
    return effect
  }

  // highlight-customShaders-namedInput

  // highlight-customShaders-backdrop
  static var glassProgram: CustomShaderProgramDefinition {
    CustomShaderProgramDefinition(passes: [
      CustomShaderPassDefinition(
        name: "blurX", source: CustomShadersSource.blurX,
        channels: [CustomShaderChannelDefinition(source: .backdrop)],
        width: 352, height: 160,
      ),
      CustomShaderPassDefinition(
        name: "Image", source: CustomShadersSource.glassY,
        channels: [CustomShaderChannelDefinition(source: .currentPass, name: "blurX")],
        width: 320, height: 128,
      ),
    ])
  }

  static func makeGlass(engine: Engine, page: DesignBlockID) throws -> DesignBlockID {
    let owner = try graphic(engine: engine, parent: page, x: 96, y: 160, width: 320, height: 128)
    let shape = try engine.block.getShape(owner)!
    for corner in ["TL", "TR", "BL", "BR"] {
      try engine.block.setFloat(shape, property: "shape/rect/cornerRadius\(corner)", value: 20)
    }
    let effect = try attach(engine: engine, owner: owner, program: "guide/glass")
    try engine.block.setFloat(effect, property: "effect/custom_shader/backdropPadding", value: 16)
    try engine.block.setKeyframes(owner, property: "opacity", keyframes: [
      Keyframe(time: 0, value: .float(0.8)),
      Keyframe(time: 1, value: .float(1)),
    ])
    return effect
  }

  // highlight-customShaders-backdrop

  struct Replay {
    let first: Data
    let earlier: Data
    let repeated: Data
  }

  // highlight-customShaders-seek
  static func replay(engine: Engine, page: DesignBlockID) async throws -> Replay {
    try engine.block.setPlaying(page, enabled: false)
    try engine.block.setPlaybackTime(page, time: 0.75)
    let first = try await engine.block.export(page, mimeType: .png)
    try engine.block.setPlaybackTime(page, time: 0.25)
    let earlier = try await engine.block.export(page, mimeType: .png)
    try engine.block.setPlaybackTime(page, time: 0.75)
    let repeated = try await engine.block.export(page, mimeType: .png)
    return Replay(first: first, earlier: earlier, repeated: repeated)
  }

  // highlight-customShaders-seek

  // highlight-customShaders-export
  static func exportMovie(engine: Engine, page: DesignBlockID) async throws -> Data {
    let stream = try await engine.block.exportVideo(page, mimeType: .mp4, options: VideoExportOptions(
      duration: 1, framerate: 30, coverTimeOffset: 0.5,
    ))
    for try await event in stream {
      try Task.checkCancellation()
      switch event {
      case let .progress(rendered, encoded, total):
        print("Rendered \(rendered), encoded \(encoded) of \(total) frames")
      case let .finished(video):
        return video
      }
    }
    throw CancellationError()
  }

  // highlight-customShaders-export

  // highlight-customShaders-update
  static func inspectAndReplace(engine: Engine, effect: DesignBlockID) throws {
    let id = try engine.block.getCustomShaderProgramId(effect)
    let original = try engine.block.getCustomShaderProgram(id)
    let inputs = try engine.block.getCustomShaderInputs(effect)
    print(try engine.block.findAllCustomShaderPrograms(), inputs.count)
    let sharp = CustomShaderProgramDefinition(passes: [CustomShaderPassDefinition(
      name: "Image", source: CustomShadersSource.copy,
      channels: [CustomShaderChannelDefinition(source: .input, name: "media")],
    )])
    try engine.block.replaceCustomShaderProgram(id, definition: sharp)
    try engine.block.replaceCustomShaderProgram(id, definition: original)
  }

  // highlight-customShaders-update

  // highlight-customShaders-remove
  static func removePrograms(engine: Engine, effects: [DesignBlockID]) throws {
    for effect in effects {
      try engine.block.destroy(effect)
    }
    for id in ["guide/blur", "guide/feedback", "guide/glass", "guide/named-blur"] {
      try engine.block.removeCustomShaderProgram(id)
    }
  }

  // highlight-customShaders-remove

  // highlight-customShaders-parameters
  static func attachTint(engine: Engine, effect: DesignBlockID) throws {
    let source = """
    void mainImage(out vec4 color, in vec2 fragCoord) {
      vec4 image = texture(iChannel0, fragCoord / iResolution.xy);
      vec3 tinted = mode == 0 ? image.rgb * tint.rgb : mix(image.rgb, tint.rgb, 0.5);
      color = vec4(mix(image.rgb, tinted, strength), image.a);
    }
    """
    try engine.block.registerCustomShaderProgram("example/tint", definition: CustomShaderProgramDefinition(
      passes: [CustomShaderPassDefinition(
        name: "Image",
        source: source,
        channels: [CustomShaderChannelDefinition(source: .effectInput)],
      )],
      parameters: [
        .float(name: "strength", label: ["en": "Strength", "de": "Stärke"],
               defaultValue: 0.5, minimum: 0, maximum: 1),
        .enumeration(name: "mode", label: ["en": "Mode", "de": "Modus"], options: [
          CustomShaderParameterOption(value: "multiply", label: ["en": "Multiply", "de": "Multiplizieren"]),
          CustomShaderParameterOption(value: "mix", label: ["en": "Mix", "de": "Mischen"]),
        ], defaultValue: "multiply"),
        .color(name: "tint", label: ["en": "Tint", "de": "Farbton"], red: 1, green: 0.6, blue: 0.2),
      ],
    ))
    try engine.block.setCustomShaderProgram(effect, id: "example/tint")
    try engine.block.setFloat(effect, property: "effect/custom_shader/parameter/float/strength", value: 0.8)
    try engine.block.setEnum(effect, property: "effect/custom_shader/parameter/enum/mode", value: "mix")
  }

  // highlight-customShaders-parameters

  static func graphic(
    engine: Engine, parent: DesignBlockID, x: Float, y: Float, width: Float, height: Float,
  ) throws -> DesignBlockID {
    let block = try engine.block.create(.graphic)
    try engine.block.setShape(block, shape: engine.block.createShape(.rect))
    let fill = try engine.block.createFill(.color)
    try engine.block.setColor(fill, property: "fill/color/value", color: .rgba(r: 0.1, g: 0.4, b: 1, a: 1))
    try engine.block.setFill(block, fill: fill)
    try engine.block.setWidth(block, value: width)
    try engine.block.setHeight(block, value: height)
    try engine.block.setPositionX(block, value: x)
    try engine.block.setPositionY(block, value: y)
    try engine.block.setDuration(block, duration: 1)
    try engine.block.appendChild(to: parent, child: block)
    return block
  }
}

private enum CustomShadersSource {
  // highlight-customShaders-clockSource
  static let feedback = """
  void mainImage(out vec4 color, in vec2 fragCoord) {
      vec2 uv = fragCoord / iResolution.xy;
      vec3 seed = 0.5 + 0.5 * cos(vec3(uv.x * 24.0 + iTime,
          uv.y * 18.0 + iLocalTime, float(iSeed) * 0.01));
      vec3 previous = texture(iChannel0, uv).rgb;
      color = vec4(iFrame == 0 ? seed : mix(previous, seed, 0.2), 1.0);
  }
  """
  // highlight-customShaders-clockSource

  static let copy = """
  void mainImage(out vec4 color, in vec2 fragCoord) {
      color = texture(iChannel0, fragCoord / iResolution.xy);
  }
  """

  // Adapted from Jam3 / Experience Monks glsl-fast-gaussian-blur, 9.glsl:
  // https://github.com/Experience-Monks/glsl-fast-gaussian-blur/blob/5dbb6e97aa43d4be9369bdd88e835f47023c5e2a/9.glsl
  // Fixed pass directions and ShaderToy entry points match the browser example.
  static let blurX = blurSource(direction: "vec2(1.0, 0.0)", backdrop: false)
  static let blurY = blurSource(direction: "vec2(0.0, 1.0)", backdrop: false)
  static let glassY = blurSource(direction: "vec2(0.0, 1.0)", backdrop: true)

  private static func blurSource(direction: String, backdrop: Bool) -> String {
    let mapping = backdrop ? "uv = (uv - iBackdropDomain.xy) / iBackdropDomain.zw;" : ""
    return """
    void mainImage(out vec4 color, in vec2 fragCoord) {
        vec2 uv = fragCoord / iResolution.xy;
        \(mapping)
        vec2 offset = \(direction) / iChannelResolution[0].xy;
        color = texture(iChannel0, uv) * 0.2270270270;
        color += texture(iChannel0, uv + offset * 1.3846153846) * 0.3162162162;
        color += texture(iChannel0, uv - offset * 1.3846153846) * 0.3162162162;
        color += texture(iChannel0, uv + offset * 3.2307692308) * 0.0702702703;
        color += texture(iChannel0, uv - offset * 3.2307692308) * 0.0702702703;
    }
    """
  }
}

/*
 Copyright (c) 2015 Jam3

 Permission is hereby granted, free of charge, to any person obtaining a copy
 of this software and associated documentation files (the "Software"), to deal
 in the Software without restriction, including without limitation the rights
 to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 copies of the Software, and to permit persons to whom the Software is
 furnished to do so, subject to the following conditions:

 The above copyright notice and this permission notice shall be included in all
 copies or substantial portions of the Software.

 THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
 SOFTWARE.
 */
