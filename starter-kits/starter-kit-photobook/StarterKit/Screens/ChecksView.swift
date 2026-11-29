import IMGLYEditor
import SwiftUI

/// "Check Book": the findings of the design check. "Select" shows the block in the page editor. The check reports,
/// it does not block the export.
struct ChecksView: View {
  @ObservedObject var store: PhotobookStore

  var body: some View {
    NavigationView {
      content
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button {
              store.eventHandler?.send(.closeSheet)
            } label: {
              Image(systemName: "xmark")
            }
            .accessibilityLabel("Close")
          }
        }
    }
  }

  @ViewBuilder private var content: some View {
    if let findings = store.findings, findings.isEmpty {
      VStack(spacing: 16) {
        Image(systemName: "checkmark.circle")
          .font(.system(size: 56))
          .foregroundStyle(.green)
        Text("The book is ready to print.")
          .multilineTextAlignment(.center)
      }
      .padding()
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    } else {
      List {
        if let findings = store.findings {
          ForEach(findings) { finding in
            FindingRow(finding: finding, blockName: store.blockName(finding)) {
              store.showBlock(finding.block)
            }
          }
        } else {
          ProgressView().frame(maxWidth: .infinity)
        }
      }
    }
  }

  private var title: String {
    switch store.findings?.count {
    case nil: "Check pending"
    case 0: "Check successful"
    case 1: "1 issue found"
    case let count?: "\(count) issues found"
    }
  }
}

private struct FindingRow: View {
  let finding: BookFinding
  let blockName: String
  let onSelect: () -> Void

  var body: some View {
    HStack {
      VStack(alignment: .leading, spacing: 2) {
        HStack(spacing: 8) {
          Circle()
            .fill(finding.severity == .failed ? Color.red : Color.orange)
            .frame(width: 8, height: 8)
          Text(finding.check.title)
        }
        Label(blockName, systemImage: icon)
          .font(.footnote)
          .foregroundStyle(.secondary)
          .lineLimit(1)
      }
      Spacer()
      Button("Select", action: onSelect)
        .buttonStyle(.borderless)
    }
  }

  private var icon: String {
    switch finding.kind {
    case .image: "photo"
    case .text: "textformat"
    case .page: "doc"
    case .other: "square.on.circle"
    }
  }
}
