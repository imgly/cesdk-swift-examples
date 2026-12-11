import Foundation
import IMGLYEngine

@MainActor
func mergeScenes(engine: Engine) async throws {
  let baseURL = try engine.guidesBaseURL
  let waveURL = baseURL.appendingPathComponent(
    "ly.img.video/videos/pexels-drone-footage-of-a-surfer-barrelling-a-wave-12715991.mp4",
  )
  let mainURL = baseURL.appendingPathComponent("ly.img.video/videos/pexels-tony-schnagl-5528015.mp4")
  let titleURL = baseURL.appendingPathComponent("ly.img.video/videos/pexels-taryn-elliott-8713114.mp4")

  // highlight-mergeScenes-build-scenes
  // Each call builds a one-page video scene and saves it to a string.
  func buildScene(videoURL: URL, duration: Double, title: String) async throws -> String {
    let scene = try engine.scene.create()
    try engine.block.setEnum(scene, property: "scene/mode", value: "Video")
    let page = try engine.block.create(.page)
    try engine.block.appendChild(to: scene, child: page)
    try engine.block.setWidth(page, value: 1920)
    try engine.block.setHeight(page, value: 1080)

    // The background track places its clips one after another and sets the page duration.
    let backgroundTrack = try engine.block.create(.track)
    try engine.block.appendChild(to: page, child: backgroundTrack)
    try engine.block.setAlwaysOnBottom(backgroundTrack, enabled: true)
    try engine.block.setPageDurationSource(page, id: backgroundTrack)

    let clip = try engine.block.create(.graphic)
    try engine.block.setShape(clip, shape: engine.block.createShape(.rect))
    try engine.block.setWidth(clip, value: 1920)
    try engine.block.setHeight(clip, value: 1080)
    let fill = try engine.block.createFill(.video)
    try engine.block.setURL(fill, property: "fill/video/fileURI", value: videoURL)
    try engine.block.setFill(clip, fill: fill)
    try await engine.block.forceLoadAVResource(fill)
    try engine.block.setDuration(clip, duration: duration)
    try engine.block.appendChild(to: backgroundTrack, child: clip)

    let text = try engine.block.create(.text)
    try engine.block.replaceText(text, text: title)
    try engine.block.setTextFontSize(text, fontSize: 120)
    try engine.block.setWidthMode(text, mode: .auto)
    try engine.block.setHeightMode(text, mode: .auto)
    try engine.block.setPositionX(text, value: 160)
    try engine.block.setPositionY(text, value: 120)
    try engine.block.setDuration(text, duration: duration)
    try engine.block.appendChild(to: page, child: text)

    return try await engine.scene.saveToString()
  }

  let intro = try await buildScene(videoURL: waveURL, duration: 3, title: "Intro")
  let outro = try await buildScene(videoURL: waveURL, duration: 3, title: "Outro")
  let titleCard = try await buildScene(videoURL: titleURL, duration: 2, title: "Chapter 2")

  // The main scene stays loaded, and the other scenes merge into it.
  _ = try await buildScene(videoURL: mainURL, duration: 8, title: "Main")
  let page = try engine.scene.getCurrentPage()!
  // highlight-mergeScenes-build-scenes

  // highlight-mergeScenes-merge-intro
  // Time 0 puts the intro first. The main clip moves 3 seconds later.
  let introBlocks = try await engine.scene.merge(from: intro, time: 0)
  // highlight-mergeScenes-merge-intro

  // highlight-mergeScenes-merge-outro
  // Without a time, the outro goes after the end.
  try await engine.scene.merge(from: outro)
  // highlight-mergeScenes-merge-outro

  // highlight-mergeScenes-merge-at-time
  // At 7 seconds, the main clip splits and the title card plays between its parts.
  let titleBlocks = try await engine.scene.merge(from: titleCard, time: 7)
  // highlight-mergeScenes-merge-at-time

  // highlight-mergeScenes-read-result
  print("Intro blocks:", introBlocks, "Title blocks:", titleBlocks)
  // 3 s intro + 8 s main + 2 s title card + 3 s outro
  print("Page duration:", try engine.block.getDuration(page))
  // highlight-mergeScenes-read-result

  // highlight-mergeScenes-merge-error
  // A time after the end of the page fails, and the scene stays unchanged.
  do {
    try await engine.scene.merge(from: outro, time: 1000)
  } catch {
    print("Merge failed:", error.localizedDescription)
  }
  // highlight-mergeScenes-merge-error

  try engine.block.setPlaybackTime(page, time: 1)
}
