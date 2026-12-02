import IMGLYEngine

/// A color property that holds a spot color, such as the stripes of the "Playful" cover.
struct SpotColorUse {
  let block: DesignBlockID
  let property: String
  let color: Color
}

extension Engine {
  /// Replaces every spot color of the scene with its RGB stand-in. The editor reads the colors of the first page
  /// once `onCreate` returns, and it cannot show a spot color, so its set-up stops with an error and skips the font
  /// library. ``restoreSpotColors(_:)`` puts the spot colors back once the editor has loaded, so the PDF keeps them.
  /// Remove both once the editor's selection colors read a spot color, which today has no `CGColor`.
  /// - Returns: The replaced colors.
  func replaceSpotColors() -> [SpotColorUse] {
    var uses: [SpotColorUse] = []
    for id in block.findAll() {
      for property in (try? block.findAllProperties(id)) ?? []
        where (try? block.getType(ofProperty: property)) == .color {
        guard let color: Color = try? block.getColor(id, property: property),
              case let .spot(name, _, _) = color else { continue }
        let rgba: RGBA = editor.getSpotColor(name: name)
        guard (try? block.setColor(id, property: property, color: .rgba(r: rgba.r, g: rgba.g, b: rgba.b, a: rgba.a)))
          != nil else { continue }
        uses.append(SpotColorUse(block: id, property: property, color: color))
      }
    }
    return uses
  }

  /// Puts back the spot colors that ``replaceSpotColors()`` replaced.
  func restoreSpotColors(_ uses: [SpotColorUse]) {
    for use in uses where block.isValid(use.block) {
      try? block.setColor(use.block, property: use.property, color: use.color)
    }
  }

  /// Starts a new history with the scene as it is, so undo cannot go back past this point.
  func startHistory() throws {
    let previous = editor.getActiveHistory()
    editor.setActiveHistory(editor.createHistory())
    editor.destroyHistory(previous)
    try editor.addUndoStep()
  }
}
