import SwiftUI
import UIKit

/// The zoom of a ``ZoomableScrollView``, for content that renders again when it is zoomed. It changes when a pinch,
/// a double tap or a scroll ends, so a render does not restart on every frame.
@MainActor
final class ZoomState: ObservableObject {
  /// The zoom, from 1 to ``ZoomableScrollView/maxZoom``.
  @Published private(set) var scale: CGFloat = 1
  /// The part of the content on screen, in the content's unzoomed coordinates.
  @Published private(set) var visibleRect: CGRect = .infinite

  /// How many times larger than its unzoomed size content at `frame` renders. Content off screen renders at 1, so
  /// a zoomed list keeps only the pages on screen large.
  func renderScale(for frame: CGRect) -> CGFloat {
    frame.intersects(visibleRect) ? scale.rounded(.up) : 1
  }

  fileprivate func update(scale: CGFloat, visibleRect: CGRect) {
    if self.scale != scale {
      self.scale = scale
    }
    // At 1 every page renders at 1 anyway, so a scroll publishes nothing.
    if scale > 1 || self.visibleRect != .infinite {
      self.visibleRect = scale > 1 ? visibleRect : .infinite
    }
  }
}

/// A scroll view that zooms its content with a pinch, up to ``maxZoom``, and with a double tap to ``doubleTapZoom``
/// at the tapped point or back to 1. SwiftUI's `ScrollView` cannot zoom, so this wraps a `UIScrollView`.
///
/// The content is laid out at the width of the scroll view. With `fillsHeight` it also takes its height, which
/// centers a single spread; without it, it is as tall as it needs, and it scrolls, like a list. Its coordinate space
/// is named ``ZoomableScrollView/contentSpace``, the space of ``ZoomState/visibleRect``.
struct ZoomableScrollView<Content: View>: UIViewRepresentable {
  static var maxZoom: CGFloat {
    4
  }

  static var doubleTapZoom: CGFloat {
    2.5
  }

  static var contentSpace: String {
    "zoomableContent"
  }

  let fillsHeight: Bool
  let zoom: ZoomState
  /// Changing it zooms back to 1, for a spread that the pager left.
  var resetToken = 0
  @ViewBuilder let content: () -> Content

  func makeCoordinator() -> Coordinator {
    Coordinator(zoom: zoom)
  }

  func makeUIView(context: Context) -> ZoomingScrollView {
    let host = UIHostingController(rootView: AnyView(rootView))
    host.view.backgroundColor = .clear
    if #available(iOS 16.4, *) {
      host.safeAreaRegions = []
    }
    let scrollView = ZoomingScrollView(host: host, fillsHeight: fillsHeight)
    scrollView.delegate = context.coordinator
    let doubleTap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.doubleTapped))
    doubleTap.numberOfTapsRequired = 2
    scrollView.addGestureRecognizer(doubleTap)
    context.coordinator.resetToken = resetToken
    return scrollView
  }

  func updateUIView(_ scrollView: ZoomingScrollView, context: Context) {
    scrollView.host.rootView = AnyView(rootView)
    scrollView.contentChanged()
    if context.coordinator.resetToken != resetToken {
      context.coordinator.resetToken = resetToken
      scrollView.setZoomScale(1, animated: false)
    }
  }

  private var rootView: some View {
    content().coordinateSpace(name: Self.contentSpace)
  }

  @MainActor
  final class Coordinator: NSObject, UIScrollViewDelegate {
    let zoom: ZoomState
    var resetToken = 0

    init(zoom: ZoomState) {
      self.zoom = zoom
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
      (scrollView as? ZoomingScrollView)?.host.view
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
      (scrollView as? ZoomingScrollView)?.centerContent()
    }

    func scrollViewDidEndZooming(_ scrollView: UIScrollView, with _: UIView?, atScale _: CGFloat) {
      publish(scrollView)
    }

    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
      if !decelerate {
        publish(scrollView)
      }
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
      publish(scrollView)
    }

    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
      publish(scrollView)
    }

    @objc func doubleTapped(_ recognizer: UITapGestureRecognizer) {
      guard let scrollView = recognizer.view as? ZoomingScrollView else { return }
      if scrollView.zoomScale > 1 {
        scrollView.setZoomScale(1, animated: true)
      } else {
        let point = recognizer.location(in: scrollView.host.view)
        let size = CGSize(width: scrollView.bounds.width / ZoomableScrollView.doubleTapZoom,
                          height: scrollView.bounds.height / ZoomableScrollView.doubleTapZoom)
        let rect = CGRect(origin: CGPoint(x: point.x - size.width / 2, y: point.y - size.height / 2), size: size)
        scrollView.zoom(to: rect, animated: true)
      }
    }

    private func publish(_ scrollView: UIScrollView) {
      guard let content = (scrollView as? ZoomingScrollView)?.host.view else { return }
      zoom.update(scale: scrollView.zoomScale, visibleRect: scrollView.convert(scrollView.bounds, to: content))
    }
  }
}

/// The `UIScrollView` of ``ZoomableScrollView``. It lays the content out again only while it is not zoomed, because
/// a zoomed content view carries the zoom in its transform.
final class ZoomingScrollView: UIScrollView {
  let host: UIHostingController<AnyView>
  private let fillsHeight: Bool
  private var measuredWidth: CGFloat = 0
  private var needsMeasure = true

  init(host: UIHostingController<AnyView>, fillsHeight: Bool) {
    self.host = host
    self.fillsHeight = fillsHeight
    super.init(frame: .zero)
    minimumZoomScale = 1
    maximumZoomScale = ZoomableScrollView<EmptyView>.maxZoom
    bouncesZoom = true
    showsHorizontalScrollIndicator = false
    contentInsetAdjustmentBehavior = .never
    addSubview(host.view)
  }

  @available(*, unavailable)
  required init?(coder _: NSCoder) {
    fatalError("init(coder:) is not supported")
  }

  /// Measures the content again at the next layout without zoom. The pages keep their size while they render again
  /// for a zoom, so a zoomed list is not measured.
  func contentChanged() {
    needsMeasure = true
    setNeedsLayout()
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    guard bounds.width > 0 else { return }
    let widthChanged = bounds.width != measuredWidth
    // A new width, such as after a rotation, starts unzoomed.
    if widthChanged, zoomScale != 1 {
      setZoomScale(1, animated: false)
    }
    guard widthChanged || (needsMeasure && zoomScale == 1) else { return }
    needsMeasure = false
    measuredWidth = bounds.width
    let height = fillsHeight
      ? bounds.height
      : host.sizeThatFits(in: CGSize(width: bounds.width, height: .greatestFiniteMagnitude)).height
    host.view.frame = CGRect(x: 0, y: 0, width: bounds.width, height: height)
    contentSize = host.view.frame.size
    centerContent()
  }

  /// Keeps content smaller than the screen in the middle, while it zooms.
  func centerContent() {
    let horizontal = max(0, (bounds.width - contentSize.width) / 2)
    let vertical = max(0, (bounds.height - contentSize.height) / 2)
    contentInset = UIEdgeInsets(top: vertical, left: horizontal, bottom: vertical, right: horizontal)
  }
}
