import Foundation
import IMGLYEngine

@MainActor
func textHyphenation(engine: Engine) async throws {
  let columnText = "Die Donaudampfschifffahrtsgesellschaft veröffentlicht ihre Sommerfahrpläne."

  let scene = try engine.scene.create(designUnit: .px)
  let page = try engine.block.create(.page)
  try engine.block.setWidth(page, value: 800)
  try engine.block.setHeight(page, value: 600)
  try engine.block.appendChild(to: scene, child: page)

  // highlight-hyphenation-createColumns
  func createColumn(x: Float) throws -> DesignBlockID {
    let text = try engine.block.create(.text)
    try engine.block.replaceText(text, text: columnText)
    // A fixed width makes the text wrap, which hyphenation needs.
    try engine.block.setWidth(text, value: 200)
    try engine.block.setPositionX(text, value: x)
    try engine.block.setPositionY(text, value: 50)
    try engine.block.setTextFontSize(text, fontSize: 32)
    try engine.block.appendChild(to: page, child: text)
    return text
  }

  let autoColumn = try createColumn(x: 40)
  let manualColumn = try createColumn(x: 300)
  let noneColumn = try createColumn(x: 560)
  // highlight-hyphenation-createColumns

  // highlight-hyphenation-listLanguages
  let languages = engine.editor.getHyphenationLanguages()
  let hasGerman = languages.contains("de")
  // highlight-hyphenation-listLanguages

  // highlight-hyphenation-auto
  if hasGerman {
    try engine.block.setEnum(autoColumn, property: "text/hyphens", value: "Auto")
    try engine.block.setString(autoColumn, property: "text/languageTag", value: "de-DE")
  }
  let autoMode = try engine.block.getEnum(autoColumn, property: "text/hyphens")
  let autoLanguage = try engine.block.getString(autoColumn, property: "text/languageTag")
  print("Mode \(autoMode), language \(autoLanguage)")
  // highlight-hyphenation-auto

  // highlight-hyphenation-softHyphens
  // U+00AD marks where a word may break; it stays invisible unless a line breaks there.
  try engine.block.replaceText(
    manualColumn,
    text: "Die Donau\u{00AD}dampf\u{00AD}schiff\u{00AD}fahrts\u{00AD}gesellschaft "
      + "veröffentlicht ihre Sommer\u{00AD}fahrpläne.",
  )
  let manualMode = try engine.block.getEnum(manualColumn, property: "text/hyphens")
  print("Soft hyphen column uses \(manualMode)")
  // highlight-hyphenation-softHyphens

  // highlight-hyphenation-none
  try engine.block.setEnum(noneColumn, property: "text/hyphens", value: "None")
  // highlight-hyphenation-none

  // highlight-hyphenation-dictionaryBaseURI
  // Replace this with the folder on your server that holds the `<id>.txt` dictionaries.
  try engine.editor.setSettingString(
    "hyphenationDictionaryBaseUri",
    value: "https://assets.example.com/cesdk/hyphenation",
  )
  // highlight-hyphenation-dictionaryBaseURI

  // highlight-hyphenation-loadingState
  for column in [autoColumn, manualColumn, noneColumn] {
    if case .pending = try engine.block.getState(column) {
      print("A dictionary is still loading for block \(column)")
    }
  }
  // highlight-hyphenation-loadingState

  assert(languages == languages.sorted())
  assert(autoMode == (hasGerman ? "Auto" : "Manual") && manualMode == "Manual")
}
