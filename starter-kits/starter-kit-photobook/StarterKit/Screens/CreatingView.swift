import SwiftUI

/// "Creating Photobook": a book whose pages turn while the photos are read and the pages are built.
struct CreatingView: View {
  let style: PhotobookStyle
  /// The share of read photos from 0 to 1, or nil while the pages are built.
  let progress: Double?

  var body: some View {
    VStack(spacing: 8) {
      TurningPages(style: style)
        .padding(.bottom, 24)
      Text("Creating Photobook…")
        .font(.title2.weight(.semibold))
      Text(progress != nil ? "Adding your photos" : "Arranging the pages")
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .padding(.bottom, 8)
      Group {
        if let progress {
          ProgressView(value: progress)
        } else {
          ProgressView()
        }
      }
      .frame(width: 200)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color(.systemBackground))
  }
}

private struct TurningPages: View {
  let style: PhotobookStyle
  @State private var turned = false

  private var pageColor: Color {
    Color(rgb: style.pageColor)
  }

  private var inkColor: Color {
    Color(rgb: style.textColor)
  }

  var body: some View {
    // The open book, with one page on top that turns from the right half to the left. Both of its sides look like
    // the pages below, so the jump back to the right at the end of each turn does not show.
    HStack(spacing: 0) {
      PageSketch(pageColor: pageColor, inkColor: inkColor)
      ZStack {
        PageSketch(pageColor: pageColor, inkColor: inkColor)
        TurningPage(angle: turned ? -180 : 0, pageColor: pageColor, inkColor: inkColor)
          .animation(.easeInOut(duration: 1.4).repeatForever(autoreverses: false), value: turned)
      }
    }
    .frame(width: 200, height: 140)
    .onAppear { turned = true }
  }
}

/// A page that turns about its leading edge. Past 90 degrees its back faces the viewer, which is drawn mirrored
/// back, so the sketch reads the right way round on the left half.
private struct TurningPage: View, Animatable {
  /// The turn in degrees, from 0 (flat on the right) to -180 (flat on the left).
  var angle: Double
  let pageColor: Color
  let inkColor: Color

  nonisolated var animatableData: Double {
    get { angle }
    set { angle = newValue }
  }

  var body: some View {
    PageSketch(pageColor: pageColor, inkColor: inkColor)
      .scaleEffect(x: angle < -90 ? -1 : 1)
      .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.4)
  }
}

private struct PageSketch: View {
  let pageColor: Color
  let inkColor: Color

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      inkColor.opacity(0.6).frame(width: 40, height: 6)
      RoundedRectangle(cornerRadius: 3).fill(inkColor.opacity(0.2)).frame(width: 80)
      inkColor.opacity(0.3).frame(width: 60, height: 4)
    }
    .padding(10)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .background(pageColor, in: RoundedRectangle(cornerRadius: 4))
  }
}

extension Color {
  /// A color from 0xRRGGBB.
  init(rgb: UInt32) {
    self.init(
      red: Double((rgb >> 16) & 0xFF) / 255,
      green: Double((rgb >> 8) & 0xFF) / 255,
      blue: Double(rgb & 0xFF) / 255,
    )
  }
}
