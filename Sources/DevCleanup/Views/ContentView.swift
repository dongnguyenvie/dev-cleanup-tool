import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = CleanupViewModel()
    @State private var showingCleanAllConfirm = false

    var body: some View {
        VStack(spacing: 0) {
            SummaryHeaderView(
                viewModel: viewModel,
                onScanAll: { Task { await viewModel.scanAll() } },
                onCleanAll: { showingCleanAllConfirm = true }
            )

            Divider()

            itemList

            Divider()

            bottomToolbar
        }
        .frame(minWidth: 760, minHeight: 500)
        .task { await viewModel.scanAll() }
        .sheet(isPresented: $showingCleanAllConfirm) {
            let cleanable = viewModel.items.filter { $0.size > 0 }.sorted { $0.size > $1.size }
            CleanConfirmModal(mode: .all(cleanable)) {
                Task { await viewModel.cleanAll() }
            }
        }
    }

    // MARK: - List

    private var itemList: some View {
        let grouped = groupedItems()

        return List {
            ForEach(grouped, id: \.category) { group in
                Section {
                    ForEach(group.items) { item in
                        CategoryRowView(item: item) {
                            Task { await viewModel.clean(item: item) }
                        }
                    }
                } header: {
                    categorySectionHeader(group.category)
                }
            }
        }
        .listStyle(.inset)
        .animation(.default, value: viewModel.items.map { $0.size })
    }

    // MARK: - Bottom Toolbar

    private var bottomToolbar: some View {
        HStack {
            Button {
                Task { await viewModel.scanAll() }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .disabled(viewModel.isScanning)
            .buttonStyle(.borderless)

            Spacer()

            if let lastScan = viewModel.lastScanDate {
                Text("Last scanned: \(lastScan.formatted(.relative(presentation: .named)))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                Text("Not yet scanned")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    // MARK: - Helpers

    private func categorySectionHeader(_ category: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(categoryColor(for: category))
                .frame(width: 8, height: 8)
            Text(category)
                .font(.headline)
                .foregroundColor(.primary)
        }
    }

    private func groupedItems() -> [(category: String, items: [CleanupItem])] {
        let sorted = viewModel.items.sorted { $0.size > $1.size }
        let categoryOrder = ["Docker", "iOS/Xcode", "Node.js", "Browser", "System", "Python"]

        var grouped: [String: [CleanupItem]] = [:]
        for item in sorted {
            grouped[item.category, default: []].append(item)
        }

        let orderedKeys = categoryOrder.filter { grouped[$0] != nil }
        let remaining = grouped.keys.filter { !categoryOrder.contains($0) }.sorted()

        return (orderedKeys + remaining).compactMap { category in
            guard let items = grouped[category] else { return nil }
            return (category: category, items: items)
        }
    }

    private func categoryColor(for category: String) -> Color {
        switch category {
        case "Docker": return .blue
        case "Node.js": return .green
        case "iOS/Xcode": return .indigo
        case "Browser": return .cyan
        case "Python": return .yellow
        case "System": return .orange
        default: return .gray
        }
    }
}
