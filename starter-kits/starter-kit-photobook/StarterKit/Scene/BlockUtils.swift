import IMGLYEngine

extension Engine {
  /// The children of `block` and all their descendants.
  func childrenTree(_ block: DesignBlockID) throws -> [DesignBlockID] {
    try self.block.getChildren(block).flatMap { try [$0] + childrenTree($0) }
  }

  /// The page that `block` sits on, or nil.
  func parentPage(_ block: DesignBlockID) throws -> DesignBlockID? {
    guard let parent = try self.block.getParent(block) else { return nil }
    return try isPage(parent) ? parent : parentPage(parent)
  }

  /// Whether `block` is a page.
  func isPage(_ block: DesignBlockID) throws -> Bool {
    try self.block.getType(block) == DesignBlockType.page.rawValue
  }

  /// Sorts `blocks` top to bottom, then left to right. Blocks whose tops are closer than half the smaller height
  /// count as one row, so small offsets do not change the reading order. Global boxes are used, so a slot inside a
  /// group sorts against the page and not against its group.
  func visuallySorted(_ blocks: [DesignBlockID]) throws -> [DesignBlockID] {
    struct Box {
      let block: DesignBlockID
      let x: Float
      let y: Float
      let height: Float
    }
    let boxes = try blocks.map {
      try Box(
        block: $0,
        x: block.getGlobalBoundingBoxX($0),
        y: block.getGlobalBoundingBoxY($0),
        height: block.getGlobalBoundingBoxHeight($0),
      )
    }.sorted { $0.y < $1.y }
    // Rows are formed first and sorted by x after, because a comparator with a tolerance is not transitive.
    var rows: [[Box]] = []
    for box in boxes {
      if let first = rows.last?.first, box.y - first.y < min(first.height, box.height) / 2 {
        rows[rows.count - 1].append(box)
      } else {
        rows.append([box])
      }
    }
    return rows.flatMap { $0.sorted { $0.x < $1.x }.map(\.block) }
  }
}
