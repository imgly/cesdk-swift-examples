import Foundation
import IMGLYEngine

@MainActor
func reversePlayback(engine: Engine) async throws {
  // highlight-reversePlayback-setup
  let scene = try engine.scene.create()
  let page = try engine.block.create(.page)
  try engine.block.appendChild(to: scene, child: page)
  try engine.block.setWidth(page, value: 1920)
  try engine.block.setHeight(page, value: 1080)

  // The clips play one after another in a track.
  let track = try engine.block.create(.track)
  try engine.block.appendChild(to: page, child: track)
  try engine.block.fillParent(track)
  // highlight-reversePlayback-setup

  let baseURL = try engine.guidesBaseURL

  // highlight-reversePlayback-addClip
  let videoURL = baseURL.appendingPathComponent(
    "ly.img.video/videos/pexels-kampus-production-8154913.mp4",
  )

  func addTrimmedClip(
    trimOffset: Double,
    trimLength: Double,
  ) async throws -> (block: DesignBlockID, fill: DesignBlockID) {
    let block = try engine.block.create(.graphic)
    try engine.block.setShape(block, shape: engine.block.createShape(.rect))
    let fill = try engine.block.createFill(.video)
    try engine.block.setURL(fill, property: "fill/video/fileURI", value: videoURL)
    try engine.block.setFill(block, fill: fill)
    try engine.block.appendChild(to: track, child: block)
    try await engine.block.forceLoadAVResource(fill)
    try engine.block.setTrimOffset(fill, offset: trimOffset)
    try engine.block.setTrimLength(fill, length: trimLength)
    try engine.block.setDuration(block, duration: trimLength)
    return (block, fill)
  }
  // highlight-reversePlayback-addClip

  // highlight-reversePlayback-checkSupport
  let firstClip = try await addTrimmedClip(trimOffset: 2, trimLength: 5)

  // The property lives on the video fill, not on the graphic block.
  let fillSupportsReverse = try engine.block.findAllProperties(firstClip.fill).contains("playback/reversed")
  let blockSupportsReverse = try engine.block.findAllProperties(firstClip.block).contains("playback/reversed")
  print("Video fill supports reverse: \(fillSupportsReverse)")
  print("Graphic block supports reverse: \(blockSupportsReverse)")
  // highlight-reversePlayback-checkSupport

  // highlight-reversePlayback-reverseVideo
  // Play the trimmed range from its end to its start.
  try engine.block.setBool(firstClip.fill, property: "playback/reversed", value: true)
  let isReversed = try engine.block.getBool(firstClip.fill, property: "playback/reversed")
  print("First clip reversed: \(isReversed)")
  // highlight-reversePlayback-reverseVideo

  // highlight-reversePlayback-withSpeed
  let fastClip = try await addTrimmedClip(trimOffset: 2, trimLength: 5)
  try engine.block.setBool(fastClip.fill, property: "playback/reversed", value: true)

  // Speed stays positive and shortens the reversed clip as it does a forward one.
  try engine.block.setPlaybackSpeed(fastClip.fill, speed: 2.0)
  let fastDuration = try engine.block.getDuration(fastClip.block)
  print("Reversed clip at 2x, duration: \(fastDuration)")
  // highlight-reversePlayback-withSpeed

  // highlight-reversePlayback-withLooping
  let loopingClip = try await addTrimmedClip(trimOffset: 1, trimLength: 2)
  try engine.block.setLooping(loopingClip.fill, looping: true)
  try engine.block.setBool(loopingClip.fill, property: "playback/reversed", value: true)

  // Three trim lengths play the reversed range three times.
  try engine.block.setDuration(loopingClip.block, duration: 6)
  // highlight-reversePlayback-withLooping

  // highlight-reversePlayback-split
  let splitClip = try await addTrimmedClip(trimOffset: 0, trimLength: 6)
  try engine.block.setBool(splitClip.fill, property: "playback/reversed", value: true)

  let secondHalf = try engine.block.split(splitClip.block, atTime: 2)
  guard let secondHalfFill = try engine.block.getFill(secondHalf) else { return }

  // The first half shows the later part of the source, so its offset is larger.
  let firstHalfOffset = try engine.block.getTrimOffset(splitClip.fill)
  let secondHalfOffset = try engine.block.getTrimOffset(secondHalfFill)
  let secondHalfReversed = try engine.block.getBool(secondHalfFill, property: "playback/reversed")
  print("First half trim offset: \(firstHalfOffset), second half trim offset: \(secondHalfOffset)")
  print("Second half reversed: \(secondHalfReversed)")
  // highlight-reversePlayback-split

  // Fit the page to the clips.
  let trackDuration = try engine.block.getChildren(track).reduce(0.0) { sum, clip in
    try sum + engine.block.getDuration(clip)
  }
  try engine.block.setDuration(page, duration: trackDuration)

  // highlight-reversePlayback-reverseAudio
  let audioBlock = try engine.block.create(.audio)
  try engine.block.appendChild(to: page, child: audioBlock)
  try engine.block.setURL(
    audioBlock,
    property: "audio/fileURI",
    value: baseURL.appendingPathComponent("ly.img.audio/audios/far_from_home.m4a"),
  )
  try await engine.block.forceLoadAVResource(audioBlock)

  // Trim the audio to the length of the page, then reverse it.
  let audioLength = try min(engine.block.getAVResourceTotalDuration(audioBlock), trackDuration)
  try engine.block.setTrimOffset(audioBlock, offset: 0)
  try engine.block.setTrimLength(audioBlock, length: audioLength)
  try engine.block.setDuration(audioBlock, duration: audioLength)
  try engine.block.setBool(audioBlock, property: "playback/reversed", value: true)
  // highlight-reversePlayback-reverseAudio

  // highlight-reversePlayback-saveAndLoad
  // The saved scene keeps the direction of each clip.
  let sceneString = try await engine.scene.saveToString()
  try await engine.scene.load(from: sceneString)

  let playableBlocks = try engine.block.find(byType: FillType.video) + engine.block.find(byType: DesignBlockType.audio)
  let reversedCount = try playableBlocks.filter { block in
    try engine.block.getBool(block, property: "playback/reversed")
  }.count
  print("Reversed clips after loading: \(reversedCount)")
  // highlight-reversePlayback-saveAndLoad
}
