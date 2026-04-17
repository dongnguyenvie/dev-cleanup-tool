import SwiftUI

struct SummaryHeaderView: View {
    @ObservedObject var viewModel: CleanupViewModel
    let onScanAll: () -> Void
    let onCleanAll: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            HStack(alignment: .top) {
                reclaimableSection
                Spacer()
                actionButtons
            }

            statsRow

            if viewModel.diskTotal > 0 {
                diskUsageBar
            }
        }
        .padding(20)
        .background(.regularMaterial)
    }

    // MARK: - Subviews

    private var reclaimableSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(formatBytes(viewModel.totalReclaimable))
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .foregroundColor(.primary)
                .contentTransition(.numericText())
                .animation(.spring(), value: viewModel.totalReclaimable)

            Text("reclaimable across \(categoryCount) categories")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 8) {
            Button(action: onScanAll) {
                Label("Scan All", systemImage: "arrow.clockwise")
                    .frame(width: 140)
            }
            .buttonStyle(.borderedProminent)
            .tint(.blue)
            .disabled(viewModel.isScanning)

            Button(action: onCleanAll) {
                Label("Clean All Safe", systemImage: "trash")
                    .frame(width: 140)
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
            .disabled(viewModel.isScanning || viewModel.isAnyCleaning || viewModel.totalReclaimable == 0)
        }
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            StatPill(
                label: "Scanned",
                value: "\(viewModel.totalScanned)/\(viewModel.items.count)",
                color: .blue
            )
            StatPill(
                label: "Reclaimable",
                value: formatBytes(viewModel.totalReclaimable),
                color: .orange
            )
            StatPill(
                label: "Freed",
                value: formatBytes(viewModel.totalFreed),
                color: .green
            )
            Spacer()

            if viewModel.isScanning {
                HStack(spacing: 6) {
                    ProgressView().scaleEffect(0.7)
                    Text("Scanning...").font(.caption).foregroundColor(.secondary)
                }
            }
        }
    }

    private var diskUsageBar: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Disk Usage")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Text("\(formatBytes(viewModel.diskUsed)) / \(formatBytes(viewModel.diskTotal))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.secondary.opacity(0.2))
                        .frame(height: 6)

                    RoundedRectangle(cornerRadius: 3)
                        .fill(usageColor)
                        .frame(
                            width: geo.size.width * usageRatio,
                            height: 6
                        )
                        .animation(.easeInOut, value: usageRatio)
                }
            }
            .frame(height: 6)
        }
    }

    // MARK: - Computed

    private var categoryCount: Int {
        Set(viewModel.items.map { $0.category }).count
    }

    private var usageRatio: CGFloat {
        guard viewModel.diskTotal > 0 else { return 0 }
        return CGFloat(viewModel.diskUsed) / CGFloat(viewModel.diskTotal)
    }

    private var usageColor: Color {
        switch usageRatio {
        case ..<0.7: return .green
        case ..<0.9: return .orange
        default: return .red
        }
    }

    private func formatBytes(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        formatter.allowedUnits = [.useGB, .useMB, .useKB]
        return formatter.string(fromByteCount: bytes)
    }
}

// MARK: - StatPill

struct StatPill: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(.callout, design: .rounded).bold())
                .foregroundColor(color)
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
