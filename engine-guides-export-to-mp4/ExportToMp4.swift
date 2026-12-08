import Foundation
import IMGLYEngine

// swiftlint:disable cyclomatic_complexity

@MainActor
func exportToMp4(engine: Engine) async throws {
  // Demo scaffolding: build a video scene with a single page and a video fill so
  // the exportVideo calls below have something to encode. In your app you would
  // start from a scene already loaded into the editor instead.
  let scene = try engine.scene.create()
  try engine.block.setEnum(scene, property: "scene/mode", value: "Video")
  let page = try engine.block.create(.page)
  try engine.block.appendChild(to: scene, child: page)
  try engine.block.setWidth(page, value: 1280)
  try engine.block.setHeight(page, value: 720)
  try engine.block.setDuration(page, duration: 5)

  let baseURL = try engine.guidesBaseURL

  let video = try engine.block.create(.graphic)
  try engine.block.setShape(video, shape: engine.block.createShape(.rect))
  let videoFill = try engine.block.createFill(.video)
  try engine.block.setURL(
    videoFill,
    property: "fill/video/fileURI",
    value: baseURL.appendingPathComponent(
      "ly.img.video/videos/pexels-drone-footage-of-a-surfer-barrelling-a-wave-12715991.mp4",
    ),
  )
  try engine.block.setFill(video, fill: videoFill)
  try engine.block.appendChild(to: page, child: video)
  try engine.block.fillParent(video)

  let exportsDirectory = FileManager.default.temporaryDirectory

  // highlight-exportToMp4-exportVideo
  let videoStream = try await engine.block.exportVideo(page, mimeType: .mp4)
  for try await event in videoStream {
    if case let .finished(video: blob) = event {
      try blob.write(to: exportsDirectory.appendingPathComponent("video.mp4"))
    }
  }
  // highlight-exportToMp4-exportVideo

  // highlight-exportToMp4-progress
  let progressStream = try await engine.block.exportVideo(page, mimeType: .mp4)
  for try await event in progressStream {
    switch event {
    case let .progress(rendered, encoded, total):
      let percent = total > 0 ? Int(Double(encoded) / Double(total) * 100) : 0
      print("Export \(percent)% — encoded \(encoded)/\(total) (rendered \(rendered))")
    case let .finished(video: blob):
      try blob.write(to: exportsDirectory.appendingPathComponent("progress.mp4"))
    }
  }
  // highlight-exportToMp4-progress

  // highlight-exportToMp4-cancel
  let exportTask = Task { () -> Blob in
    let stream = try await engine.block.exportVideo(page, mimeType: .mp4)
    for try await event in stream {
      try Task.checkCancellation()
      if case let .finished(video: blob) = event {
        return blob
      }
    }
    throw CancellationError()
  }
  // Call exportTask.cancel() from another task to abort the export.
  let exportedBlob = try await exportTask.value
  try exportedBlob.write(to: exportsDirectory.appendingPathComponent("cancellable.mp4"))
  // highlight-exportToMp4-cancel

  // highlight-exportToMp4-resolution
  let resolutionOptions = VideoExportOptions(
    framerate: 30,
    targetWidth: 1920,
    targetHeight: 1080,
  )
  let resolutionStream = try await engine.block.exportVideo(page, mimeType: .mp4, options: resolutionOptions)
  for try await event in resolutionStream {
    if case let .finished(video: blob) = event {
      try blob.write(to: exportsDirectory.appendingPathComponent("video-1080p.mp4"))
    }
  }
  // highlight-exportToMp4-resolution

  // highlight-exportToMp4-quality
  let qualityOptions = VideoExportOptions(
    h264Profile: .high,
    h264Level: 52,
    videoBitrate: 8_000_000,
  )
  let qualityStream = try await engine.block.exportVideo(page, mimeType: .mp4, options: qualityOptions)
  for try await event in qualityStream {
    if case let .finished(video: blob) = event {
      try blob.write(to: exportsDirectory.appendingPathComponent("video-high.mp4"))
    }
  }
  // highlight-exportToMp4-quality

  // highlight-exportToMp4-cover
  // Override current playback with a cover from the exported video start.
  let coverOptions = VideoExportOptions(coverTimeOffset: 0)
  let coverStream = try await engine.block.exportVideo(page, mimeType: .mp4, options: coverOptions)
  for try await event in coverStream {
    if case let .finished(video: blob) = event {
      try blob.write(to: exportsDirectory.appendingPathComponent("video-cover.mp4"))
    }
  }
  // highlight-exportToMp4-cover

  // highlight-exportToMp4-partial
  let partialOptions = VideoExportOptions(
    timeOffset: 1,
    duration: 2,
  )
  let partialStream = try await engine.block.exportVideo(page, mimeType: .mp4, options: partialOptions)
  for try await event in partialStream {
    if case let .finished(video: blob) = event {
      try blob.write(to: exportsDirectory.appendingPathComponent("video-clip.mp4"))
    }
  }
  // highlight-exportToMp4-partial

  // highlight-exportToMp4-scene
  // A second page of the same size, which a cross-fade blends in.
  _ = try engine.block.duplicate(page)
  let crossFade = try engine.block.createTransition(.crossFade)
  try engine.block.setDuration(crossFade, duration: 0.5)
  try engine.block.setTransition(page, transition: crossFade)

  // Two pages of 5 s, less the 0.5 s overlap of the cross-fade.
  let sceneStream = try await engine.block.exportVideo(scene, mimeType: .mp4)
  for try await event in sceneStream {
    if case let .finished(video: blob) = event {
      try blob.write(to: exportsDirectory.appendingPathComponent("all-pages.mp4"))
    }
  }
  // highlight-exportToMp4-scene
}

// swiftlint:enable cyclomatic_complexity
