import Foundation
import IMGLYEngine

@MainActor
func useTemplatesPageTemplates(engine: Engine) async throws {
  let baseURL = try engine.guidesBaseURL
  let businessCardURL = baseURL
    .appendingPathComponent("ly.img.templates/templates/cesdk_business_card_1.scene")

  // highlight-pageTemplates-setup
  let scene = try engine.scene.create()
  let firstPage = try engine.block.create(.page)
  try engine.block.setWidth(firstPage, value: 1200)
  try engine.block.setHeight(firstPage, value: 800)
  try engine.block.appendChild(to: scene, child: firstPage)
  // highlight-pageTemplates-setup

  // highlight-pageTemplates-registerSource
  let pageTemplateMimeType = "application/ubq-page-template"
  try engine.asset.addLocalSource(
    sourceID: "my.page.templates",
    supportedMimeTypes: [pageTemplateMimeType],
  )
  try engine.asset.addAsset(
    to: "my.page.templates",
    asset: AssetDefinition(
      id: "business-card",
      meta: [
        "uri": businessCardURL.absoluteString,
        "thumbUri": baseURL
          .appendingPathComponent("ly.img.templates/thumbnails/cesdk_business_card_1.jpg")
          .absoluteString,
        "mimeType": pageTemplateMimeType,
      ],
      label: ["en": "Business Card"],
    ),
  )
  // highlight-pageTemplates-registerSource

  // highlight-pageTemplates-insertURL
  let secondPage = try await engine.scene.insertPageTemplate(from: businessCardURL)
  // highlight-pageTemplates-insertURL

  // highlight-pageTemplates-insertIndex
  try await engine.scene.insertPageTemplate(from: businessCardURL, index: 0)
  // highlight-pageTemplates-insertIndex

  // highlight-pageTemplates-apply
  try await engine.scene.applyPageTemplate(to: firstPage, from: businessCardURL)
  // highlight-pageTemplates-apply

  // highlight-pageTemplates-savePage
  let pageTemplate = try await engine.block.saveToString(blocks: [secondPage])
  try await engine.scene.insertPageTemplate(from: pageTemplate)
  // highlight-pageTemplates-savePage

  // highlight-pageTemplates-assetApply
  if let asset = try await engine.asset.fetchAsset(sourceID: "my.page.templates", assetID: "business-card") {
    let insertedPage = try await engine.asset.apply(sourceID: "my.page.templates", assetResult: asset)
    print("Inserted page: \(String(describing: insertedPage))")
  }
  // highlight-pageTemplates-assetApply

  // highlight-pageTemplates-errors
  do {
    try await engine.scene.insertPageTemplate(from: businessCardURL, index: 99)
  } catch {
    print("Page template not inserted: \(error)")
  }
  // highlight-pageTemplates-errors

  let pages = try engine.scene.getPages()
  precondition(pages.count == 5, "expected 5 pages, got \(pages.count)")
  precondition(pages[1] == firstPage && pages[2] == secondPage)
}
