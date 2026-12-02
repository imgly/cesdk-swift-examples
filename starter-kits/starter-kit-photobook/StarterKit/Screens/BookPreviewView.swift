import IMGLYEngine
import SwiftUI

/// What the preview shows side by side: the pages, and nil for a blank page.
private typealias Spread = [PreviewPage?]

/// The spreads of a bound book. It opens on its jacket: the back, the spine and the cover lie flat side by side. The
/// inside pages then face each other in pairs, which puts the first inside page on the right with a blank page on
/// its left. A blank page closes the book too, when the number of inside pages is even.
private func spreads(of pages: [PreviewPage]) -> [Spread] {
  guard pages.count >= 3 else { return pages.map { [$0] } }
  let cover = pages.first { $0.role == .cover } ?? pages[0]
  let spine = pages.first { $0.role == .spine } ?? pages[pages.count - 2]
  let back = pages.first { $0.role == .back } ?? pages[pages.count - 1]
  let inside: [PreviewPage?] = pages.filter { $0 != cover && $0 != spine && $0 != back }
  guard !inside.isEmpty else { return [[back, spine, cover]] }
  let sides = [nil] + inside + (inside.count.isMultiple(of: 2) ? [nil] : [])
  return [[back, spine, cover]] + stride(from: 0, to: sides.count, by: 2).map { Array(sides[$0 ..< $0 + 2]) }
}

/// The label under each page by scene index: "Back", "Cover", "Page 2" and so on. The spine has none. An inside page
/// has the number of the pages overview, which counts the cover too, as "Check Book" does.
private func labels(of pages: [PreviewPage]) -> [Int: String] {
  pages.reduce(into: [:]) { labels, page in
    switch page.role {
    case .cover: labels[page.index] = "Cover"
    case .back: labels[page.index] = "Back"
    case .spine: labels[page.index] = ""
    case .inside: labels[page.index] = "Page \(page.index + 1)"
    }
  }
}

/// The state of the PDF export that the preview shows.
private enum ExportState: Identifiable {
  case running(progress: Float)
  case failed(String)

  /// One id for every state, so the sheet stays open from one state to the next.
  var id: String {
    "export"
  }
}

/// "Preview Book": the book as double pages, either as a list or one double page per swipe. A pinch or a double tap
/// zooms in place: the whole list, like a PDF reader, or the double page on screen. The pages come from the print
/// PDF, which is exported first unless the book has not changed since the last export, so "Share" sends the file that
/// the preview shows.
struct BookPreviewView: View {
  @ObservedObject var store: PhotobookStore

  @State private var pages: [PreviewPage] = []
  @State private var renderer: PageRenderer?
  @State private var swipeMode = false
  @State private var export: ExportState?
  @State private var exportTask: Task<Void, Never>?
  @State private var currentSpread = 0

  var body: some View {
    let spreads = spreads(of: pages)
    let labels = labels(of: pages)
    NavigationStack {
      Group {
        if let renderer {
          if swipeMode {
            TabView(selection: $currentSpread) {
              ForEach(spreads.indices, id: \.self) { index in
                PagedSpread(spread: spreads[index], labels: labels, renderer: renderer,
                            isCurrent: currentSpread == index)
                  .tag(index)
              }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))
          } else {
            SpreadList(spreads: spreads, labels: labels, renderer: renderer)
          }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(Color(.secondarySystemBackground))
      .navigationTitle("Preview Book")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Close") { store.showPreview = false }
        }
        ToolbarItem(placement: .primaryAction) {
          Button {
            swipeMode.toggle()
          } label: {
            Image(systemName: swipeMode ? "list.bullet" : "rectangle.split.2x1")
          }
          .accessibilityLabel("Switch view")
        }
      }
      .safeAreaInset(edge: .bottom) {
        Group {
          if let renderer {
            ShareLink(item: renderer.url) {
              Label("Share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
            }
          } else {
            Button {} label: {
              Label("Share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
            }
            .disabled(true)
          }
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .padding()
        .background(.bar)
      }
    }
    .sheet(item: $export, onDismiss: cancelExport) { state in
      ExportSheet(state: state) { export = nil }
        .presentationDetents([.height(280)])
    }
    .onAppear {
      guard pages.isEmpty, let engine = store.engine else { return }
      pages = (try? engine.previewPages()) ?? []
      if let url = store.exportedPDF, !store.bookChangedSinceExport {
        renderer = PageRenderer(url: url, pages: pages)
      } else {
        startExport(engine: engine)
      }
    }
  }

  private func startExport(engine: Engine) {
    // The preview shows no PDF of an older book, and a cancelled export leaves none.
    store.exportedPDF = nil
    store.bookChangedSinceExport = false
    export = .running(progress: 0)
    exportTask = Task {
      do {
        let url = try await engine.exportBookPDF(originals: store.originals) { progress in
          if case .running = export {
            export = .running(progress: progress)
          }
        }
        guard !Task.isCancelled else { return }
        store.exportedPDF = url
        renderer = PageRenderer(url: url, pages: pages)
        export = nil
      } catch {
        if !Task.isCancelled {
          export = .failed(error.localizedDescription)
        }
      }
    }
  }

  /// Stops a running export. The preview closes when it has no PDF to show.
  private func cancelExport() {
    exportTask?.cancel()
    exportTask = nil
    if renderer == nil {
      store.showPreview = false
    }
  }
}

private struct SpreadView: View {
  let spread: Spread
  let labels: [Int: String]
  let renderer: PageRenderer
  /// How many times larger than on screen the pages render, for a zoomed spread.
  var renderScale: CGFloat = 1

  var body: some View {
    // A blank page takes the shape of the page it faces.
    let fallback = spread.compactMap(\.self).first?.aspectRatio ?? 1
    let ratios = spread.map { $0?.aspectRatio ?? fallback }
    let spreadRatio = ratios.reduce(0, +)
    VStack(spacing: 4) {
      GeometryReader { proxy in
        HStack(spacing: 0) {
          ForEach(spread.indices, id: \.self) { side in
            PageView(page: spread[side], renderer: renderer, renderScale: renderScale)
              .frame(width: proxy.size.width * ratios[side] / spreadRatio)
          }
        }
      }
      .aspectRatio(spreadRatio, contentMode: .fit)
      GeometryReader { proxy in
        HStack(spacing: 0) {
          ForEach(spread.indices, id: \.self) { side in
            Text(spread[side].flatMap { labels[$0.index] } ?? "")
              .font(.caption)
              .lineLimit(1)
              .frame(width: proxy.size.width * ratios[side] / spreadRatio)
          }
        }
      }
      .frame(height: 20)
    }
  }
}

/// The spreads one below the other. A pinch or a double tap zooms the whole list, and a zoomed list scrolls both
/// ways. The spreads are not lazy, because the zoom needs the height of the whole list.
private struct SpreadList: View {
  let spreads: [Spread]
  let labels: [Int: String]
  let renderer: PageRenderer

  @StateObject private var zoom = ZoomState()

  var body: some View {
    ZoomableScrollView(fillsHeight: false, zoom: zoom) {
      VStack(spacing: 24) {
        ForEach(spreads.indices, id: \.self) { index in
          ZoomedSpreadView(spread: spreads[index], labels: labels, renderer: renderer, zoom: zoom)
        }
      }
      .padding()
    }
  }
}

/// One spread of the pager. A pinch or a double tap zooms it, and a drag moves it while it is zoomed, so the pager
/// swipes only at 1. It zooms back out when the pager leaves it.
private struct PagedSpread: View {
  let spread: Spread
  let labels: [Int: String]
  let renderer: PageRenderer
  let isCurrent: Bool

  @StateObject private var zoom = ZoomState()
  @State private var resetToken = 0

  var body: some View {
    ZoomableScrollView(fillsHeight: true, zoom: zoom, resetToken: resetToken) {
      ZoomedSpreadView(spread: spread, labels: labels, renderer: renderer, zoom: zoom)
        .padding()
    }
    .onChange(of: isCurrent) { current in
      if !current {
        resetToken += 1
      }
    }
  }
}

/// A spread in a ``ZoomableScrollView``. On screen its pages render at the zoom, rounded up, so details stay sharp.
private struct ZoomedSpreadView: View {
  let spread: Spread
  let labels: [Int: String]
  let renderer: PageRenderer
  @ObservedObject var zoom: ZoomState

  @State private var frame: CGRect = .zero

  var body: some View {
    SpreadView(spread: spread, labels: labels, renderer: renderer, renderScale: zoom.renderScale(for: frame))
      .background(GeometryReader { proxy in
        let frame = proxy.frame(in: .named(ZoomableScrollView<EmptyView>.contentSpace))
        Color.clear
          .onAppear { self.frame = frame }
          .onChange(of: frame) { self.frame = $0 }
      })
  }
}

private struct PageView: View {
  let page: PreviewPage?
  let renderer: PageRenderer
  let renderScale: CGFloat

  @Environment(\.displayScale) private var displayScale
  @State private var image: UIImage?
  @State private var isRendering = true

  var body: some View {
    Group {
      if let page {
        renderedPage(page)
      } else {
        // The paper of a blank page, which stays white in dark mode.
        Color.white
      }
    }
    .shadow(color: .black.opacity(0.2), radius: 3, y: 2)
  }

  private func renderedPage(_ page: PreviewPage) -> some View {
    GeometryReader { proxy in
      let width = min(max(proxy.size.width * displayScale * renderScale, 200), 3000)
      ZStack {
        Color(.systemGray5)
        if let image {
          Image(uiImage: image).resizable()
        } else if isRendering {
          ProgressView()
        }
      }
      // A render at a new width keeps the old image until it ends.
      .task(id: "\(page.index)-\(Int(width))") {
        if let rendered = await renderer.render(index: page.index, width: width) {
          image = rendered
        }
        isRendering = false
      }
    }
  }
}

/// The sheet of the "Exporting…" state: a progress ring with the percentage.
private struct ExportSheet: View {
  let state: ExportState
  let onClose: () -> Void

  var body: some View {
    VStack(spacing: 16) {
      switch state {
      case let .running(progress):
        ZStack {
          Circle().stroke(Color(.systemGray5), lineWidth: 6)
          Circle()
            .trim(from: 0, to: CGFloat(progress))
            .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 6, lineCap: .round))
            .rotationEffect(.degrees(-90))
          Text("\(Int((progress * 100).rounded()))%").font(.title2.monospacedDigit())
        }
        .frame(width: 120, height: 120)
        Text("Exporting PDF").font(.headline)
      case let .failed(message):
        Text("Export failed").font(.headline)
        Text(message).font(.subheadline).foregroundStyle(.secondary)
        Button("Close", action: onClose)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .padding()
  }
}
