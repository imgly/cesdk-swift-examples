import Foundation
import IMGLYEngine

@MainActor
func createAudioAdjustSpeed(engine: Engine) async throws {
  // highlight-createAudioAdjustSpeed-setup
  let scene = try engine.scene.create()
  try engine.block.setEnum(scene, property: "scene/mode", value: "Video")
  let page = try engine.block.create(.page)
  try engine.block.appendChild(to: scene, child: page)
  try engine.block.setWidth(page, value: 1920)
  try engine.block.setHeight(page, value: 1080)
  // highlight-createAudioAdjustSpeed-setup

  let baseURL = try engine.guidesBaseURL

  // highlight-createAudioAdjustSpeed-createAudio
  let audioBlock = try engine.block.create(.audio)
  try engine.block.setURL(
    audioBlock,
    property: "audio/fileURI",
    value: baseURL.appendingPathComponent("ly.img.audio/audios/far_from_home.m4a"),
  )
  // Wait for the audio resource to load so duration and speed APIs work correctly.
  try await engine.block.forceLoadAVResource(audioBlock)
  // highlight-createAudioAdjustSpeed-createAudio

  // highlight-createAudioAdjustSpeed-setSlowMotion
  // Slow Motion Audio (0.5x — half speed, doubles duration).
  let slowAudioBlock = try engine.block.duplicate(audioBlock)
  try engine.block.appendChild(to: page, child: slowAudioBlock)
  try engine.block.setTimeOffset(slowAudioBlock, offset: 0)
  try engine.block.setPlaybackSpeed(slowAudioBlock, speed: 0.5)
  // highlight-createAudioAdjustSpeed-setSlowMotion

  // highlight-createAudioAdjustSpeed-setNormalSpeed
  // Normal Speed Audio (1.0x — original playback rate).
  let normalAudioBlock = try engine.block.duplicate(audioBlock)
  try engine.block.appendChild(to: page, child: normalAudioBlock)
  try engine.block.setTimeOffset(normalAudioBlock, offset: 5)
  try engine.block.setPlaybackSpeed(normalAudioBlock, speed: 1.0)

  // Query current speed to verify the change.
  let currentSpeed = try engine.block.getPlaybackSpeed(normalAudioBlock)
  print("Normal speed block set to: \(currentSpeed)x")
  // highlight-createAudioAdjustSpeed-setNormalSpeed

  // highlight-createAudioAdjustSpeed-setMaximumSpeed
  // Maximum Speed Audio (10.0x, reduces duration to 1/10).
  let maxSpeedAudioBlock = try engine.block.duplicate(audioBlock)
  try engine.block.appendChild(to: page, child: maxSpeedAudioBlock)
  try engine.block.setTimeOffset(maxSpeedAudioBlock, offset: 10)
  try engine.block.setPlaybackSpeed(maxSpeedAudioBlock, speed: 10.0)
  // highlight-createAudioAdjustSpeed-setMaximumSpeed

  // highlight-createAudioAdjustSpeed-speedAndDuration
  // Log duration changes to demonstrate the speed-duration relationship.
  let slowDuration = try engine.block.getDuration(slowAudioBlock)
  let normalDuration = try engine.block.getDuration(normalAudioBlock)
  let maxDuration = try engine.block.getDuration(maxSpeedAudioBlock)

  print(String(format: "Slow motion (0.5x) duration: %.2fs", slowDuration))
  print(String(format: "Normal speed (1.0x) duration: %.2fs", normalDuration))
  print(String(format: "Maximum speed (10.0x) duration: %.2fs", maxDuration))
  // highlight-createAudioAdjustSpeed-speedAndDuration

  // highlight-createAudioAdjustSpeed-speedOverTime
  // Play an 8-second clip at normal speed, then twice as fast from 4 s on.
  // Keyframe times are normalized over the block duration: 4 / 8 = 0.5.
  let rampAudioBlock = try engine.block.duplicate(audioBlock)
  try engine.block.appendChild(to: page, child: rampAudioBlock)
  try engine.block.setTimeOffset(rampAudioBlock, offset: 15)
  try engine.block.setDuration(rampAudioBlock, duration: 8)
  try engine.block.setKeyframes(rampAudioBlock, property: "playback/speed", keyframes: [
    Keyframe(time: 0, value: .float(1), easing: .hold),
    Keyframe(time: 0.5, value: .float(2), easing: .hold),
  ])
  // highlight-createAudioAdjustSpeed-speedOverTime

  // Remove the original audio block (we only need the duplicates).
  try engine.block.destroy(audioBlock)

  // highlight-createAudioAdjustSpeed-export
  let sceneContent = try await engine.scene.saveToString()
  // highlight-createAudioAdjustSpeed-export

  _ = sceneContent
}
