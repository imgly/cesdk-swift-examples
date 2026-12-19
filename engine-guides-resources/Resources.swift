import Foundation
import IMGLYEngine

@MainActor
func resources(engine: Engine) async throws {
  // highlight-resources-setup
  let scene = try engine.scene.create()
  let page = try engine.block.create(.page)
  try engine.block.appendChild(to: scene, child: page)
  // highlight-resources-setup

  let baseURL = try engine.guidesBaseURL

  // highlight-resources-onDemandLoading
  // Create a graphic block with an image fill.
  // The image loads on-demand when the engine renders the block.
  let imageBlock = try engine.block.create(.graphic)
  let rectShape = try engine.block.createShape(.rect)
  try engine.block.setShape(imageBlock, shape: rectShape)

  let imageFill = try engine.block.createFill(.image)
  try engine.block.setURL(
    imageFill,
    property: "fill/image/imageFileURI",
    value: baseURL.appendingPathComponent("ly.img.image/images/sample_4.jpg"),
  )
  try engine.block.setFill(imageBlock, fill: imageFill)
  try engine.block.setEnum(imageBlock, property: "contentFill/mode", value: "Cover")
  try engine.block.appendChild(to: page, child: imageBlock)
  // highlight-resources-onDemandLoading

  // highlight-resources-preloadResources
  // Preload all resources in the scene before rendering.
  try await engine.block.forceLoadResources([scene])

  // Preload specific blocks only.
  let graphics = try engine.block.find(byType: .graphic)
  try await engine.block.forceLoadResources(graphics)
  // highlight-resources-preloadResources

  // highlight-resources-preloadAV
  // Create a video fill and preload its resource to query properties.
  let videoBlock = try engine.block.create(.graphic)
  let videoShape = try engine.block.createShape(.rect)
  try engine.block.setShape(videoBlock, shape: videoShape)

  let videoFill = try engine.block.createFill(.video)
  try engine.block.setURL(
    videoFill,
    property: "fill/video/fileURI",
    value: baseURL.appendingPathComponent(
      "ly.img.video/videos/pexels-drone-footage-of-a-surfer-barrelling-a-wave-12715991.mp4",
    ),
  )
  try engine.block.setFill(videoBlock, fill: videoFill)
  try engine.block.setEnum(videoBlock, property: "contentFill/mode", value: "Cover")
  try engine.block.appendChild(to: page, child: videoBlock)

  try await engine.block.forceLoadAVResource(videoFill)

  let duration = try engine.block.getAVResourceTotalDuration(videoFill)
  let videoWidth = try engine.block.getVideoWidth(videoFill)
  let videoHeight = try engine.block.getVideoHeight(videoFill)
  print("Video: \(duration)s, \(videoWidth)x\(videoHeight)")
  // highlight-resources-preloadAV

  // highlight-resources-findTransient
  // Find transient resources that won't survive serialization.
  let transientResources = try engine.editor.findAllTransientResources()
  for resource in transientResources {
    print("Transient: \(resource.url), \(resource.size) bytes")
  }
  // highlight-resources-findTransient

  // highlight-resources-findMediaURIs
  // Get all media URIs referenced in the scene.
  let mediaURIs = try engine.editor.findAllMediaURIs()
  for uri in mediaURIs {
    print("Media URI: \(uri)")
  }
  // highlight-resources-findMediaURIs

  // highlight-resources-findAllResourceURIs
  let oldBase = "https://staging.example.com/"
  let newBase = "https://cdn.example.com/"
  for uri in try engine.editor.findAllResourceURIs() where uri.absoluteString.hasPrefix(oldBase) {
    let path = uri.absoluteString.dropFirst(oldBase.count)
    try engine.editor.relocateResource(currentURL: uri, relocatedURL: URL(string: newBase + path)!)
  }
  // highlight-resources-findAllResourceURIs

  // highlight-resources-findUnusedBlocks
  // List blocks that are not attached to any scene and free their memory before saving.
  let unusedBlocks = engine.block.findAllUnused()
  for blockID in unusedBlocks {
    try engine.block.destroy(blockID)
  }
  print("Destroyed \(unusedBlocks.count) unused blocks")
  // highlight-resources-findUnusedBlocks

  // highlight-resources-detectMIMEType
  // Detect the MIME type of a resource.
  let imageURL = baseURL.appendingPathComponent("ly.img.image/images/sample_4.jpg")
  let mimeType = try await engine.editor.getMIMEType(url: imageURL)
  print("MIME type: \(mimeType)")
  // highlight-resources-detectMIMEType

  // highlight-resources-relocate
  // Update a resource's URL mapping after moving it to a new location.
  let currentURL = URL(string: "https://example.com/old-location/image.jpg")!
  let relocatedURL = URL(string: "https://cdn.example.com/new-location/image.jpg")!
  try engine.editor.relocateResource(currentURL: currentURL, relocatedURL: relocatedURL)
  // highlight-resources-relocate

  // highlight-resources-persistTransient
  // Save the scene with a persistence callback for transient resources.
  let sceneString = try await engine.scene.saveToString(
    allowedResourceSchemes: ["http", "https"],
    onDisallowedResourceScheme: { url, _ in
      // Upload the resource to permanent storage and return the new URL.
      // let permanentURL = try await uploadToCDN(url)
      // return permanentURL
      url
    },
  )
  print("Saved scene (\(sceneString.count) characters)")
  // highlight-resources-persistTransient
}

// highlight-resources-awaitDrawn
// Wait until the canvas draws a page with all of its content loaded,
// for example before you read drawn state or export thumbnails.
@MainActor
func awaitPageDrawn(engine: Engine, page: DesignBlockID) async throws -> Bool {
  // Only a frame that the canvas draws ends the wait, so cancel the task
  // when no canvas draws the engine. The cancel makes the call throw.
  let wait = Task { try await engine.block.awaitDrawn(page) }
  let timeout = Task {
    try await Task.sleep(nanoseconds: 10_000_000_000)
    wait.cancel()
  }
  defer { timeout.cancel() }
  // false means the frame did not draw the page, for example because the viewport culls it.
  return try await wait.value
}

// highlight-resources-awaitDrawn
