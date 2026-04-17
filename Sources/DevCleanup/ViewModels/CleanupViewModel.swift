import Foundation
import SwiftUI

@MainActor
final class CleanupViewModel: ObservableObject {
    @Published var items: [CleanupItem] = CleanupCategory.allItems()
    @Published var isScanning: Bool = false
    @Published var totalFreed: Int64 = 0
    @Published var lastScanDate: Date?
    @Published var diskUsed: Int64 = 0
    @Published var diskTotal: Int64 = 0

    private let analyzer = DiskAnalyzerService()
    private let cleaner = CleanupService()

    var totalReclaimable: Int64 {
        items.reduce(0) { $0 + $1.size }
    }

    var totalScanned: Int {
        items.filter { $0.size > 0 || $0.lastCleaned != nil }.count
    }

    var isAnyCleaning: Bool {
        items.contains { $0.isCleaning }
    }

    // MARK: - Scanning

    func scanAll() async {
        guard !isScanning else { return }
        isScanning = true
        defer {
            isScanning = false
            lastScanDate = Date()
        }

        await withTaskGroup(of: (UUID, ScanResult).self) { group in
            for item in items {
                let itemId = item.id
                let itemCopy = item
                group.addTask {
                    let result = await self.analyzer.calculate(for: itemCopy)
                    return (itemId, result)
                }
                updateItem(id: item.id) { $0.isScanning = true }
            }

            for await (id, result) in group {
                updateItem(id: id) {
                    $0.size = result.total
                    $0.pathSizes = result.pathSizes
                    $0.isScanning = false
                }
            }
        }

        await fetchDiskUsage()
    }

    // MARK: - Cleaning

    func clean(item: CleanupItem) async {
        updateItem(id: item.id) { $0.isCleaning = true; $0.error = nil }
        defer { updateItem(id: item.id) { $0.isCleaning = false } }

        do {
            let freed = try await cleaner.clean(item: item)
            totalFreed += freed
            updateItem(id: item.id) {
                $0.size = 0
                $0.lastCleaned = Date()
                $0.error = nil
            }
        } catch {
            updateItem(id: item.id) { $0.error = error.localizedDescription }
        }
    }

    func cleanAll() async {
        let cleanableItems = items.filter { $0.size > 0 && !$0.isCleaning }
        await withTaskGroup(of: Void.self) { group in
            for item in cleanableItems {
                let itemCopy = item
                group.addTask { await self.clean(item: itemCopy) }
            }
        }
    }

    // MARK: - Disk Info

    func fetchDiskUsage() async {
        guard let attrs = try? FileManager.default.attributesOfFileSystem(
            forPath: NSHomeDirectory()
        ) else { return }

        let total = (attrs[.systemSize] as? Int64) ?? 0
        let free = (attrs[.systemFreeSize] as? Int64) ?? 0
        diskTotal = total
        diskUsed = total - free
    }

    // MARK: - Helpers

    private func updateItem(id: UUID, transform: (inout CleanupItem) -> Void) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        transform(&items[index])
    }
}
