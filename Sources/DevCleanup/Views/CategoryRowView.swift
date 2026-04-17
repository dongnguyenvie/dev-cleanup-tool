import SwiftUI

struct CategoryRowView: View {
    let item: CleanupItem
    let onClean: () -> Void

    @State private var showingConfirm = false

    var body: some View {
        HStack(spacing: 12) {
            leadingSection
            centerSection
            Spacer()
            trailingSection
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .sheet(isPresented: $showingConfirm) {
            CleanConfirmModal(mode: .single(item), onConfirm: onClean)
        }
    }

    // MARK: - Sections

    private var leadingSection: some View {
        HStack(spacing: 10) {
            Image(systemName: item.icon)
                .font(.title3)
                .foregroundColor(categoryColor)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.body)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)

                Text(item.category)
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(categoryColor.opacity(0.15))
                    .foregroundColor(categoryColor)
                    .clipShape(Capsule())
            }
        }
    }

    private var centerSection: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(item.description)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)

            if let error = item.error {
                Text(error)
                    .font(.caption2)
                    .foregroundColor(.red)
                    .lineLimit(1)
            }

            if let lastCleaned = item.lastCleaned {
                Text("Cleaned \(lastCleaned.formatted(.relative(presentation: .named)))")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: 300, alignment: .leading)
    }

    private var trailingSection: some View {
        HStack(spacing: 8) {
            sizeBadge
            cleanButton
        }
    }

    private var sizeBadge: some View {
        Group {
            if item.isScanning {
                ProgressView()
                    .scaleEffect(0.6)
                    .frame(width: 70)
            } else {
                Text(item.size > 0 ? formatBytes(item.size) : "—")
                    .font(.system(.callout, design: .rounded).bold())
                    .foregroundColor(sizeColor)
                    .frame(minWidth: 70, alignment: .trailing)
                    .contentTransition(.numericText())
                    .animation(.spring(), value: item.size)
            }
        }
    }

    private var cleanButton: some View {
        Button { showingConfirm = true } label: {
            Group {
                if item.isCleaning {
                    ProgressView().scaleEffect(0.7)
                } else {
                    Text("Clean")
                }
            }
            .frame(width: 54)
        }
        .buttonStyle(.bordered)
        .tint(.red)
        .disabled(item.size == 0 || item.isCleaning || item.isScanning)
    }

    // MARK: - Helpers

    private var sizeColor: Color {
        switch item.size {
        case ..<0: return .secondary
        case 0: return .secondary
        case 1..<1_073_741_824: return .orange      // < 1 GB
        case 1_073_741_824..<5_368_709_120: return .orange  // 1–5 GB
        default: return .red                          // > 5 GB
        }
    }

    private var categoryColor: Color {
        switch item.category {
        case "Docker": return .blue
        case "Node.js": return .green
        case "iOS/Xcode": return .indigo
        case "Browser": return .cyan
        case "Python": return .yellow
        case "System": return .orange
        default: return .gray
        }
    }

    private func formatBytes(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        formatter.allowedUnits = [.useGB, .useMB, .useKB]
        return formatter.string(fromByteCount: bytes)
    }
}
