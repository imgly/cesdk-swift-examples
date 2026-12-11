import Combine
import Foundation
import IMGLYEngine
import SwiftUI

// highlight-placeControls-model
@MainActor
final class PlaceControlsPageButtons: ObservableObject {
  enum Control {
    case addPage, pageActions
  }

  struct PageButton: Identifiable {
    let id: ScreenAnchor
    let page: DesignBlockID
    let pageNumber: Int
    let control: Control
    var point: CGPoint = .zero
    var pageRect: CGRect = .zero
    var state: ScreenAnchorState = .hidden
  }

  @Published private(set) var buttons: [ScreenAnchor: PageButton] = [:]
  let engine: Engine
  private var subscription: AnyCancellable?
  private var eventTask: Task<Void, Never>?
  private var resyncTask: Task<Void, Never>?
  // The pages that the anchors belong to, so a change of the pages shows.
  private var anchoredPages: [DesignBlockID] = []

  init(engine: Engine) {
    self.engine = engine
  }

  // highlight-placeControls-model

  // highlight-placeControls-photoBook
  func createPhotoBook() throws -> DesignBlockID {
    let scene = try engine.scene.create()
    try engine.scene.setAutoLayout(.horizontal)
    for _ in 0 ..< 3 {
      let page = try engine.block.create(.page)
      try engine.block.setWidth(page, value: 800)
      try engine.block.setHeight(page, value: 600)
      try engine.block.appendChild(to: scene, child: page)
    }
    return scene
  }

  // highlight-placeControls-photoBook

  // highlight-placeControls-addAnchors
  func addAnchors() throws {
    guard let scene = try engine.scene.get() else { return }
    let spacing = try engine.block.getFloat(scene, property: "scene/pageSpacing")
    for (index, page) in try engine.scene.getPages().enumerated() {
      let addAnchor = try engine.block.addScreenAnchor(page, x: 1, y: 0.5, offsetX: spacing / 2)
      buttons[addAnchor] = PageButton(id: addAnchor, page: page, pageNumber: index + 1, control: .addPage)
      // The top left corner of the page, 40 points up, so the buttons do not cover the page title.
      let actionsAnchor = try engine.block.addScreenAnchor(page, x: 0, y: 0, offsetY: -40)
      buttons[actionsAnchor] = PageButton(id: actionsAnchor, page: page, pageNumber: index + 1, control: .pageActions)
    }
    anchoredPages = try engine.scene.getPages()
  }

  // highlight-placeControls-addAnchors

  // highlight-placeControls-subscribe
  func startTracking() {
    subscription = engine.block.onScreenAnchorsChangedPublisher.sink { [weak self] updates in
      self?.apply(updates)
    }
    startSyncing()
  }

  // highlight-placeControls-subscribe

  // highlight-placeControls-sync
  /// Follows the page changes of the app and the engine, for example undo or a scene load.
  /// The block events come after each update in which a block changed.
  private func startSyncing() {
    let engine = engine
    eventTask = Task { [weak self] in
      for await _ in engine.event.subscribe(to: []) {
        try? self?.syncAnchors()
      }
    }
  }

  /// Anchors the buttons to the pages again when the list of pages changed.
  func syncAnchors() throws {
    guard try engine.scene.getPages() != anchoredPages else { return }
    try removeAnchors()
    try addAnchors()
  }

  // highlight-placeControls-sync

  // highlight-placeControls-state
  private func apply(_ updates: [ScreenAnchorUpdate]) {
    var buttonRemoved = false
    for update in updates {
      if update.state == .removed {
        buttonRemoved = buttonRemoved || buttons[update.anchor] != nil
        buttons[update.anchor] = nil
        continue
      }
      buttons[update.anchor]?.point = update.point
      buttons[update.anchor]?.pageRect = update.rect
      buttons[update.anchor]?.state = update.state
    }
    // A loaded scene can use the old page ids for other pages, so the list of pages stays the same.
    // The task anchors the buttons again after the engine update.
    if buttonRemoved {
      anchoredPages = []
      resyncTask?.cancel()
      resyncTask = Task { [weak self] in
        guard !Task.isCancelled else { return }
        try? self?.syncAnchors()
      }
    }
  }

  // highlight-placeControls-state

  // highlight-placeControls-addPage
  func addPage(after page: DesignBlockID) throws {
    guard let scene = try engine.scene.get(),
          let index = try engine.block.getChildren(scene).firstIndex(of: page) else { return }
    let newPage = try engine.block.create(.page)
    try engine.block.setWidth(newPage, value: engine.block.getWidth(page))
    try engine.block.setHeight(newPage, value: engine.block.getHeight(page))
    try engine.block.insertChild(into: scene, child: newPage, at: index + 1)
    try engine.editor.addUndoStep()
    try syncAnchors()
  }

  func duplicatePage(_ page: DesignBlockID) throws {
    guard let scene = try engine.scene.get(),
          let index = try engine.block.getChildren(scene).firstIndex(of: page) else { return }
    // The copy is not attached, so that it goes after the page and not to the end of the book.
    let copy = try engine.block.duplicate(page, attachToParent: false)
    try engine.block.insertChild(into: scene, child: copy, at: index + 1)
    try engine.editor.addUndoStep()
    try syncAnchors()
  }

  func deletePage(_ page: DesignBlockID) throws {
    // Keep one page, otherwise the book has no button to add a page.
    guard try engine.scene.getPages().count > 1 else { return }
    try engine.block.destroy(page)
    try engine.editor.addUndoStep()
    try syncAnchors()
  }

  // highlight-placeControls-addPage

  // highlight-placeControls-remove
  func removeAnchors() throws {
    for anchor in buttons.keys {
      // The engine ends the anchor of a destroyed page itself, so the removal can fail.
      try? engine.block.removeScreenAnchor(anchor)
    }
    buttons = [:]
  }

  func stopTracking() throws {
    subscription = nil
    eventTask?.cancel()
    eventTask = nil
    resyncTask?.cancel()
    resyncTask = nil
    try removeAnchors()
  }
  // highlight-placeControls-remove
}

// highlight-placeControls-view
struct PlaceControlsPhotoBookView: View {
  /// Two 32-point buttons with a spacing of 8 points.
  private static let pageActionsWidth: CGFloat = 72

  @StateObject private var pageButtons: PlaceControlsPageButtons

  init(engine: Engine) {
    _pageButtons = StateObject(wrappedValue: PlaceControlsPageButtons(engine: engine))
  }

  var body: some View {
    ZStack {
      Canvas(engine: pageButtons.engine)
      ZStack {
        ForEach(Array(pageButtons.buttons.values)) { button in
          switch button.control {
          case .addPage:
            addPageControls(button)
          case .pageActions:
            // The anchor point can leave the canvas before the buttons do, so show `.outsideViewport` too.
            // This is safe for page anchors only: a block in a page out of view keeps its old position.
            // A row that is not wider than its page ends before the next page starts,
            // so the rows of neighbour pages do not overlap.
            if button.state != .hidden, button.pageRect.width >= Self.pageActionsWidth {
              pageActions(button)
            }
          }
        }
      }
      .clipped()
    }
    .onAppear {
      Task { await start() }
    }
    .onDisappear {
      try? pageButtons.stopTracking()
    }
  }

  @ViewBuilder private func addPageControls(_ button: PlaceControlsPageButtons.PageButton) -> some View {
    if button.state != .hidden {
      Text("Page \(button.pageNumber)")
        .font(.caption)
        .frame(width: button.pageRect.width)
        .position(x: button.pageRect.midX, y: button.pageRect.maxY + 16)
        .allowsHitTesting(false)
      Button {
        try? pageButtons.addPage(after: button.page)
      } label: {
        Image(systemName: "plus.circle.fill")
          .font(.title)
      }
      .buttonStyle(PlainButtonStyle())
      .position(button.point)
    }
  }

  private func pageActions(_ button: PlaceControlsPageButtons.PageButton) -> some View {
    HStack(spacing: 8) {
      Button {
        try? pageButtons.duplicatePage(button.page)
      } label: {
        Label("Duplicate page", systemImage: "plus.square.on.square")
          .frame(width: 32, height: 32)
      }
      Button {
        try? pageButtons.deletePage(button.page)
      } label: {
        Label("Delete page", systemImage: "trash")
          .frame(width: 32, height: 32)
      }
    }
    .labelStyle(.iconOnly)
    .buttonStyle(PlainButtonStyle())
    .fixedSize()
    // The zero-size frame puts the bottom left corner of the buttons on the anchor point.
    .frame(width: 0, height: 0, alignment: .bottomLeading)
    .position(button.point)
  }

  // highlight-placeControls-view

  // highlight-placeControls-start
  private func start() async {
    do {
      let engine = pageButtons.engine
      // Coming back to the view keeps the scene and its pages, so create the photo book only once.
      let scene = try engine.scene.get() ?? pageButtons.createPhotoBook()
      pageButtons.startTracking()
      try pageButtons.addAnchors()
      try await engine.scene.zoom(to: scene, paddingLeft: 40, paddingTop: 40, paddingRight: 40, paddingBottom: 40)
    } catch {
      print("Photo book setup failed: \(error)")
    }
  }
  // highlight-placeControls-start
}

/// Hosts the photo book with its own engine, as a screen of an app would.
struct PlaceControlsOnCanvasView: View {
  @State private var engine: Engine?

  var body: some View {
    Group {
      if let engine {
        PlaceControlsPhotoBookView(engine: engine)
      } else {
        ProgressView()
      }
    }
    .onAppear {
      // Coming back to the view keeps the engine and its scene.
      guard engine == nil else { return }
      Task {
        engine = try? await Engine(
          license: secrets.licenseKey, // pass nil for evaluation mode with watermark
          userID: "<your unique user id>",
        )
      }
    }
  }
}

// MARK: - Test-runnable entry point

/// Runs the code paths of `PlaceControlsPhotoBookView` against an offscreen engine, without a SwiftUI view.
@MainActor
func placeControlsOnCanvas(engine: Engine) async throws {
  let pageButtons = PlaceControlsPageButtons(engine: engine)
  let scene = try pageButtons.createPhotoBook()
  pageButtons.startTracking()
  try pageButtons.addAnchors()
  try await engine.scene.zoom(to: scene, paddingLeft: 40, paddingTop: 40, paddingRight: 40, paddingBottom: 40)
  await placeControlsNextAnchorUpdate(engine: engine)
  print("Buttons after setup: \(pageButtons.buttons.count)")

  let firstPage = try engine.scene.getPages()[0]
  try pageButtons.addPage(after: firstPage)
  await placeControlsNextAnchorUpdate(engine: engine)
  print("Buttons after adding a page: \(pageButtons.buttons.count)")

  try pageButtons.duplicatePage(firstPage)
  await placeControlsNextAnchorUpdate(engine: engine)
  print("Buttons after duplicating a page: \(pageButtons.buttons.count)")

  try pageButtons.deletePage(firstPage)
  await placeControlsNextAnchorUpdate(engine: engine)
  print("Buttons after deleting a page: \(pageButtons.buttons.count)")

  try engine.block.destroy(engine.scene.getPages()[3])
  await placeControlsNextAnchorUpdate(engine: engine)
  print("Buttons after destroying a page: \(pageButtons.buttons.count)")

  try pageButtons.stopTracking()
}

/// Waits for the next element of the anchor stream. The publisher sink runs before the stream resumes this task.
@MainActor
private func placeControlsNextAnchorUpdate(engine: Engine) async {
  for await _ in engine.block.onScreenAnchorsChanged {
    break
  }
}
