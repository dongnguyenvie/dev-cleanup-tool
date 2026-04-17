import Foundation

struct CleanupItem: Identifiable {
    let id: UUID
    let name: String
    let icon: String
    let category: String
    let paths: [String]
    let shellCommand: String?
    let description: String
    var size: Int64
    var pathSizes: [String: Int64]
    var isScanning: Bool
    var isCleaning: Bool
    var lastCleaned: Date?
    var error: String?

    init(
        id: UUID = UUID(),
        name: String,
        icon: String,
        category: String,
        paths: [String] = [],
        shellCommand: String? = nil,
        description: String,
        size: Int64 = 0,
        pathSizes: [String: Int64] = [:],
        isScanning: Bool = false,
        isCleaning: Bool = false,
        lastCleaned: Date? = nil,
        error: String? = nil
    ) {
        self.id = id
        self.name = name
        self.icon = icon
        self.category = category
        self.paths = paths
        self.shellCommand = shellCommand
        self.description = description
        self.size = size
        self.pathSizes = pathSizes
        self.isScanning = isScanning
        self.isCleaning = isCleaning
        self.lastCleaned = lastCleaned
        self.error = error
    }
}
