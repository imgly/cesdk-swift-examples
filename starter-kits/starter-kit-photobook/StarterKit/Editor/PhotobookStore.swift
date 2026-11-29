import Combine
import Foundation
import IMGLYEditor
import IMGLYEngine
import SwiftUI

/// The state of one open photobook, which the editor configuration and the kit's own screens share.
@MainActor
final class PhotobookStore: ObservableObject {
  let session: PhotobookSession
  let content: PhotobookContent

  /// Whether the editor finished building the book, so the "Creating" screen can go.
  @Published var isBuilt = false
  /// The findings of the last design check, or nil while the first check runs.
  @Published var findings: [BookFinding]?
  @Published var showPreview = false
  @Published var showLeaveAlert = false
  /// Whether the editor could not build the book, for example without network.
  @Published var showLoadError = false
  /// Shown when a photo from the library finds no empty slot on the page.
  @Published var showNoEmptySlot = false
  /// The index of the current page in the page editor, as the editor reports it in `onChanged`.
  var pageIndex = 0 {
    didSet { resumeWaiters() }
  }

  /// The engine of the editor, once it has loaded the book.
  private(set) weak var engine: Engine?
  /// The event handler of the editor. The editor's configuration holds this store, so a strong reference to the
  /// editor's handler would keep both alive after the editor closes.
  private weak var eventHandlerObject: AnyObject?
  var eventHandler: EditorEventHandler? {
    eventHandlerObject as? EditorEventHandler
  }

  /// The spot colors that `replaceSpotColors()` took out of the scene until the editor has loaded.
  var spotColors: [SpotColorUse] = []
  /// The pixel sizes of photos by URI, for the low resolution check. Nil when a photo cannot be read.
  var photoSizes: [String: (width: Int, height: Int)?] = [:]
  /// The original photo of each editing copy, by the URI of the copy. The export draws the originals.
  let originals: [String: String]
  /// The print PDF of the last export, which the preview shows and shares.
  var exportedPDF: URL?
  /// Whether the book changed after the export of `exportedPDF` started.
  var bookChangedSinceExport = true

  private var checkTask: Task<Void, Never>?
  private var layoutTask: Task<Void, Error>?

  init(session: PhotobookSession, content: PhotobookContent) {
    self.session = session
    self.content = content
    for photo in session.photos {
      photoSizes[photo.url.absoluteString] = (photo.width, photo.height)
    }
    originals = session.photos.reduce(into: [:]) { originals, photo in
      originals[photo.url.absoluteString] = photo.originalURL?.absoluteString
    }
  }

  func attach(engine: Engine, eventHandler: EditorEventHandler) {
    self.engine = engine
    // The editor's handler is a class, so it can be held weakly.
    eventHandlerObject = eventHandler as AnyObject
  }

  /// Stops the pending check and the layouts that are still being applied when the editor closes.
  func detach() {
    checkTask?.cancel()
    layoutTask?.cancel()
  }

  // MARK: - Pages overview

  /// Opens the pages overview, or rebuilds it after the kit changed the page order. Every page is shown first,
  /// otherwise the overview has no thumbnails for the pages that the page editor hid.
  func openPagesOverview() {
    try? engine?.showAllPages()
    eventHandler?.send(.setViewMode(.pages))
  }

  /// Back leaves the page editor for the pages overview, and the pages overview for "Create new Book".
  func back(from viewMode: EditorViewMode) {
    if viewMode == .pages {
      showLeaveAlert = true
    } else {
      openPagesOverview()
    }
  }

  // MARK: - Design check

  /// Checks the design shortly after the last change, so a burst of changes runs one check.
  func scheduleCheck() {
    checkTask?.cancel()
    checkTask = Task { [weak self] in
      try? await Task.sleep(nanoseconds: 300_000_000)
      guard let self, !Task.isCancelled, let engine, (try? engine.scene.get()) != nil else { return }
      let findings = try? await engine.validateBook { [weak self] uri in await self?.photoSize(uri) }
      if !Task.isCancelled, let findings {
        self.findings = findings
      }
    }
  }

  private func photoSize(_ uri: String) async -> (width: Int, height: Int)? {
    if let known = photoSizes[uri] {
      return known
    }
    let size = URL(string: uri).flatMap(PhotoImport.pixelSize(of:))
    photoSizes[uri] = size
    return size
  }

  /// Opens the page editor on the page of `block` and selects `block`. The editor offers no event to open a page by
  /// index, so the page is reached with "next page" and "previous page" steps.
  func showBlock(_ block: DesignBlockID) {
    guard let engine, let eventHandler, engine.block.isValid(block),
          let page = try? engine.isPage(block) ? block : engine.parentPage(block) else { return }
    eventHandler.send(.closeSheet)
    eventHandler.send(.setViewMode(.edit))
    Task {
      // The editor switches the view mode while it handles the event. `onChanged` reports the page changes of the
      // page editor, but not a switch from the pages overview, so the steps start from the engine's current page.
      guard let pages = try? engine.scene.getPages(), let target = pages.firstIndex(of: page),
            let current = try? engine.scene.getCurrentPage().flatMap(pages.firstIndex(of:)) else { return }
      let steps = target - current
      pageIndex = current
      for _ in 0 ..< abs(steps) {
        eventHandler.send(steps > 0 ? .navigateToNextPage : .navigateToPreviousPage)
      }
      guard await wait(until: { $0.pageIndex == target }) else { return }
      if block != page, engine.block.isValid(block),
         (try? engine.block.isAllowedByScope(block, key: "editor/select")) == true {
        try? engine.block.findAllSelected().forEach { try engine.block.setSelected($0, selected: false) }
        try? engine.block.setSelected(block, selected: true)
      }
    }
  }

  /// A task that waits for a state of the editor, see ``wait(until:)``.
  private struct Waiter {
    let condition: (PhotobookStore) -> Bool
    let continuation: CheckedContinuation<Bool, Never>
  }

  private var waiters: [UUID: Waiter] = [:]

  /// Waits until `condition` holds for the store, or gives up after two seconds.
  /// - Returns: Whether `condition` holds.
  private func wait(until condition: @escaping (PhotobookStore) -> Bool) async -> Bool {
    if condition(self) {
      return true
    }
    let id = UUID()
    return await withCheckedContinuation { continuation in
      waiters[id] = Waiter(condition: condition, continuation: continuation)
      Task {
        try? await Task.sleep(nanoseconds: 2_000_000_000)
        waiters.removeValue(forKey: id)?.continuation.resume(returning: false)
      }
    }
  }

  private func resumeWaiters() {
    for (id, waiter) in waiters where waiter.condition(self) {
      waiters.removeValue(forKey: id)
      waiter.continuation.resume(returning: true)
    }
  }

  /// The name of a finding's block in the check sheet: the text itself, or where the block is.
  func blockName(_ finding: BookFinding) -> String {
    guard let engine, engine.block.isValid(finding.block) else { return "" }
    let page = try? engine.isPage(finding.block) ? finding.block : engine.parentPage(finding.block)
    let pageName = page.map(pageName) ?? ""
    switch finding.kind {
    case .text:
      let text = (try? engine.block.getString(finding.block, property: "text/text")) ?? ""
      return text.count > 25 ? text.prefix(24) + "…" : text
    case .image: return "Image on \(pageName)"
    case .page: return pageName
    case .other: return "Element on \(pageName)"
    }
  }

  private func pageName(_ page: DesignBlockID) -> String {
    switch try? engine?.block.getKind(page) {
    case PhotobookPageKind.cover: "the cover"
    case PhotobookPageKind.spine: "the spine"
    case PhotobookPageKind.back: "the back"
    // The number in the pages overview, which counts the cover too.
    default: "page \(((try? engine?.scene.getPages().firstIndex(of: page)) ?? 0) + 1)"
    }
  }

  // MARK: - Layouts

  /// Opens "Select Layout" for `page`.
  /// - Parameter isNewPage: Whether "Add Page" just created `page`. Closing the picker without a layout removes such
  ///   a page again.
  func openLayoutPicker(for page: DesignBlockID, isNewPage: Bool) {
    eventHandler?.send(.openSheet(style: .default(detent: .imgly.medium, detents: [.imgly.medium, .imgly.large])) {
      LayoutPickerView(store: self, page: page, isNewPage: isNewPage)
    })
  }

  /// Applies `layout` to `page` after the layouts tapped before it, so the page ends on the layout tapped last.
  func applyLayout(_ layout: PageLayout, to page: DesignBlockID) async throws {
    let previous = layoutTask
    let task = Task { [engine] in
      // Each layout waits for the one before it, so a cancel goes down the chain.
      _ = await withTaskCancellationHandler { await previous?.result } onCancel: { previous?.cancel() }
      guard !Task.isCancelled, let engine, engine.block.isValid(page) else { return }
      try await engine.applyLayout(layout, to: page)
    }
    layoutTask = task
    try await task.value
  }

  /// Waits until the layouts that are still being applied are done.
  func waitForLayouts() async {
    _ = await layoutTask?.result
  }

  // MARK: - Check sheet

  func openChecks() {
    eventHandler?.send(.openSheet(style: .default(detent: .imgly.medium, detents: [.imgly.medium, .imgly.large])) {
      ChecksView(store: self)
    })
  }
}
