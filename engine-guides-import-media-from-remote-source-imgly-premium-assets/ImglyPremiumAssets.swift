import Foundation
import IMGLYEngine

// highlight-imglyPremium-model
// Matches `ly.img.templates.premium/content.json` in the CE.SDK asset archive.
private struct PremiumTemplateManifest: Decodable {
  struct Template: Decodable {
    let id: String
    let groups: [String]?
    let label: [String: String]?
    let tags: [String: [String]]?
    let meta: [String: String]
  }

  let id: String
  let assets: [Template]
}

// highlight-imglyPremium-model

@MainActor
func imglyPremiumAssets(engine: Engine) async throws {
  // A design scene the premium templates apply into. In your app this is
  // whatever the user is currently editing.
  let scene = try engine.scene.create()
  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 1080)
  try engine.block.setHeight(page, value: 1080)
  try engine.block.appendChild(to: scene, child: page)

  // The example runs offline, so a saved scene at the asset archive's path
  // stands in for a hosted template. In production `hostingURL` is your server
  // or CDN with the extracted `ly.img.templates.premium` folder.
  let hostingURL = FileManager.default.temporaryDirectory
    .appendingPathComponent("premium-\(UUID().uuidString)", isDirectory: true)
  let templateDirURL = hostingURL
    .appendingPathComponent("ly.img.templates.premium/templates/e-commerce", isDirectory: true)
  try FileManager.default.createDirectory(at: templateDirURL, withIntermediateDirectories: true)
  let archive = try await engine.scene.saveToArchive()
  try archive.write(to: templateDirURL.appendingPathComponent("e-commerce_retro_story_n99.zip"))
  let baseURL = hostingURL.absoluteString

  // highlight-imglyPremium-manifest
  let manifestJSON = """
  {
    "version": "5.0.0",
    "id": "ly.img.templates.premium",
    "assets": [
      {
        "id": "ly.img.templates.premium.e-commerce.e-commerce_retro_story_n99",
        "groups": ["e-commerce"],
        "label": { "en": "70s Retro Sale" },
        "tags": { "en": ["70s", "retro", "fashion", "online-store"] },
        "meta": {
          "uri": "{{base_url}}/ly.img.templates.premium/templates/e-commerce/e-commerce_retro_story_n99.zip",
          "thumbUri": "{{base_url}}/ly.img.templates.premium/thumbnails/e-commerce/e-commerce_retro_story_n99.jpg",
          "mimeType": "scene/zip"
        }
      }
    ]
  }
  """
  let manifest = try JSONDecoder().decode(
    PremiumTemplateManifest.self,
    from: Data(manifestJSON.utf8),
  )
  // highlight-imglyPremium-manifest

  // highlight-imglyPremium-source
  // Other setup code, such as the sample content of the Serve Assets guide, can
  // register this ID first, and the engine rejects a second source with it.
  if engine.asset.findAllSources().contains(manifest.id) {
    try engine.asset.removeSource(sourceID: manifest.id)
  }
  try engine.asset.addLocalSource(sourceID: manifest.id, applyAsset: { @MainActor [weak engine] asset in
    guard let engine, let uri = asset.meta?["uri"], let url = URL(string: uri) else {
      return nil
    }
    try await engine.scene.load(from: url)
    return nil
  })
  // highlight-imglyPremium-source

  // highlight-imglyPremium-addTemplates
  for template in manifest.assets {
    let resolvedMeta = template.meta.mapValues {
      $0.replacingOccurrences(of: "{{base_url}}", with: baseURL)
    }
    try engine.asset.addAsset(
      to: manifest.id,
      asset: AssetDefinition(
        id: template.id,
        groups: template.groups,
        meta: resolvedMeta,
        label: template.label,
        tags: template.tags,
      ),
    )
  }
  // highlight-imglyPremium-addTemplates

  // highlight-imglyPremium-verify
  let templates = try await engine.asset.findAssets(
    sourceID: manifest.id,
    query: .init(query: nil, page: 0, groups: ["e-commerce"], perPage: 10),
  )
  print("Premium templates available:", templates.total)
  // highlight-imglyPremium-verify

  // highlight-imglyPremium-apply
  if let first = templates.assets.first {
    let appliedBlock = try await engine.asset.apply(sourceID: manifest.id, assetResult: first)
    print("Applied template, resulting block:", appliedBlock as Any)
  }
  // highlight-imglyPremium-apply
}
