import Foundation
import IMGLYEngine

@MainActor
func textDesigns(engine: Engine) async throws {
  let scene = try engine.scene.create(designUnit: .px)
  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 1200)
  try engine.block.setHeight(page, value: 600)
  try engine.block.appendChild(to: scene, child: page)

  let baseURL = try engine.guidesBaseURL
  // highlight-textDesigns-catalog
  let sourceID = "ly.img.text.designs"
  let catalog = baseURL.appendingPathComponent(sourceID).appendingPathComponent("content.json")
  try await engine.asset.addLocalAssetSourceFromJSON(catalog)
  // highlight-textDesigns-catalog

  // highlight-textDesigns-lookup
  guard let fitLines = try await engine.asset.fetchAsset(sourceID: sourceID, assetID: "imgly_text_design_fit_lines"),
        let blocks = try await engine.asset.fetchAsset(sourceID: sourceID, assetID: "imgly_text_design_blocks")
  else {
    throw CocoaError(.fileReadNoSuchFile)
  }
  // highlight-textDesigns-lookup

  // highlight-textDesigns-apply
  let headline = try engine.block.create(.text)
  try engine.block.appendChild(to: page, child: headline)
  try engine.block.setWidthMode(headline, mode: .absolute)
  try engine.block.setWidth(headline, value: 510)
  try engine.block.replaceText(headline, text: "Make\nevery little\nmoment\ncount today")
  try await engine.asset.applyToBlock(sourceID: sourceID, assetResult: fitLines, block: headline)
  // highlight-textDesigns-apply

  // highlight-textDesigns-reflow
  let banner = try engine.block.create(.text)
  try engine.block.appendChild(to: page, child: banner)
  try engine.block.replaceText(banner, text: "Make every moment count")
  try await engine.asset.applyToBlock(sourceID: sourceID, assetResult: blocks, block: banner)
  try engine.block.replaceText(banner, text: "Make every little moment count today")
  try engine.block.setWidthMode(banner, mode: .absolute)
  try engine.block.setWidth(banner, value: 510)
  try engine.block.setInt(banner, property: "text/designSeed", value: 65)
  // highlight-textDesigns-reflow

  try engine.block.setTextColor(headline, color: .rgba(r: 0.1, g: 0.2, b: 0.5, a: 1))
  try engine.block.setTextColor(banner, color: .rgba(r: 0.63, g: 0.22, b: 0.15, a: 1))
  try await engine.block.forceLoadResources([headline, banner])
  try engine.block.setPositionX(headline, value: 60)
  try engine.block.setPositionY(headline, value: 55)
  try engine.block.setPositionX(banner, value: 630)
  try engine.block.setPositionY(banner, value: 118)
  try await engine.captureGuide(page, label: "hero")
}
