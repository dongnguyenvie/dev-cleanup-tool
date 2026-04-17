import SwiftUI

struct CleanConfirmModal: View {
    enum Mode {
        case single(CleanupItem)
        case all([CleanupItem])
    }

    let mode: Mode
    let onConfirm: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var isExpanded = false

    private let collapseLimit = 4

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerSection
            Divider()
            ScrollView { pathListSection }
                .frame(maxHeight: 320)
            Divider()
            actionButtons
        }
        .frame(width: 500)
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "trash.circle.fill")
                .font(.title)
                .foregroundColor(.red)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(16)
    }

    // MARK: - Path List

    private var pathListSection: some View {
        let rows = pathRows
        let visible = isExpanded ? rows : Array(rows.prefix(collapseLimit))
        let remaining = rows.count - collapseLimit

        return VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(visible.enumerated()), id: \.offset) { _, row in
                PathRowView(label: row.label, size: row.size, isCommand: row.isCommand)
                Divider().padding(.leading, 44)
            }
            if !isExpanded && remaining > 0 {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { isExpanded = true }
                } label: {
                    Label("Show \(remaining) more…", systemImage: "chevron.down")
                        .font(.caption)
                        .foregroundColor(.accentColor)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
        }
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        HStack {
            Spacer()
            Button("Cancel") { dismiss() }
                .keyboardShortcut(.escape)
            Button(confirmLabel, role: .destructive) {
                dismiss()
                onConfirm()
            }
            .keyboardShortcut(.return)
            .buttonStyle(.borderedProminent)
            .tint(.red)
        }
        .padding(16)
    }

    // MARK: - Computed

    private var title: String {
        switch mode {
        case .single(let item): return "Clean \"\(item.name)\"?"
        case .all(let items): return "Clean \(items.count) items?"
        }
    }

    private var subtitle: String {
        let bytes = ByteCountFormatter.string(fromByteCount: totalSize, countStyle: .file)
        switch mode {
        case .single: return "This will permanently free \(bytes) from your disk."
        case .all(let items): return "This will free \(bytes) across \(items.count) items. This cannot be undone."
        }
    }

    private var totalSize: Int64 {
        switch mode {
        case .single(let item): return item.size
        case .all(let items): return items.reduce(0) { $0 + $1.size }
        }
    }

    private var confirmLabel: String {
        switch mode {
        case .single: return "Clean"
        case .all: return "Clean All"
        }
    }

    private struct PathRow {
        let label: String
        let size: Int64
        let isCommand: Bool
    }

    private var pathRows: [PathRow] {
        switch mode {
        case .single(let item):
            if item.pathSizes.isEmpty {
                let label = item.shellCommand ?? item.description
                return [PathRow(label: label, size: item.size, isCommand: true)]
            }
            return item.pathSizes
                .map { PathRow(label: $0.key, size: $0.value, isCommand: false) }
                .filter { $0.size > 0 }
                .sorted { $0.size > $1.size }
        case .all(let items):
            return items
                .map { PathRow(label: $0.name, size: $0.size, isCommand: false) }
                .sorted { $0.size > $1.size }
        }
    }
}

// MARK: - PathRowView

private struct PathRowView: View {
    let label: String
    let size: Int64
    let isCommand: Bool

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: isCommand ? "terminal" : "folder")
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 16)
            Text(displayLabel)
                .font(.system(.caption, design: isCommand ? .monospaced : .default))
                .foregroundColor(.primary)
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer()
            if size > 0 {
                Text(ByteCountFormatter.string(fromByteCount: size, countStyle: .file))
                    .font(.caption.bold())
                    .foregroundColor(size > 1_073_741_824 ? .red : .orange)
                    .monospacedDigit()
            }
            if !isCommand, let url = resolvedURL {
                Button {
                    NSWorkspace.shared.open(url)
                } label: {
                    Image(systemName: "arrow.up.forward.square")
                        .font(.caption)
                        .foregroundColor(.accentColor)
                }
                .buttonStyle(.plain)
                .opacity(isHovered ? 1 : 0)
                .help("Open in Finder")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
    }

    private var displayLabel: String {
        label.replacingOccurrences(of: NSHomeDirectory(), with: "~")
    }

    private var resolvedURL: URL? {
        let expanded = label.hasPrefix("~")
            ? NSHomeDirectory() + label.dropFirst()
            : label
        let url = URL(fileURLWithPath: expanded)
        return FileManager.default.fileExists(atPath: expanded) ? url : nil
    }
}
