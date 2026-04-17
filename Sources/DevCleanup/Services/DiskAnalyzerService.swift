import Foundation

struct ScanResult {
    let total: Int64
    let pathSizes: [String: Int64]
}

struct DiskAnalyzerService {

    func calculate(for item: CleanupItem) async -> ScanResult {
        if item.paths.isEmpty && item.shellCommand != nil {
            let total = await estimateShellCommandSize(for: item)
            return ScanResult(total: total, pathSizes: [:])
        }
        var pathSizes: [String: Int64] = [:]
        var total: Int64 = 0
        for path in item.paths {
            let size = folderSize(at: path)
            pathSizes[path] = size
            total += size
        }
        return ScanResult(total: total, pathSizes: pathSizes)
    }

    func folderSize(at path: String) -> Int64 {
        let url = URL(fileURLWithPath: path)
        guard FileManager.default.fileExists(atPath: path) else { return 0 }

        let keys: [URLResourceKey] = [.fileSizeKey, .isRegularFileKey, .isDirectoryKey]
        guard let enumerator = FileManager.default.enumerator(
            at: url,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return 0 }

        var totalSize: Int64 = 0
        for case let fileURL as URL in enumerator {
            guard let resourceValues = try? fileURL.resourceValues(forKeys: Set(keys)),
                  resourceValues.isRegularFile == true,
                  let fileSize = resourceValues.fileSize else { continue }
            totalSize += Int64(fileSize)
        }
        return totalSize
    }

    // MARK: - Private

    private func estimateShellCommandSize(for item: CleanupItem) async -> Int64 {
        if item.category == "Docker" {
            return await estimateDockerSize()
        }
        if item.name.contains("Simulator") {
            return estimateSimulatorSize()
        }
        return 0
    }

    private func estimateDockerSize() async -> Int64 {
        let result = try? await runShell("docker system df --format '{{json .}}'")
        guard let output = result, !output.isEmpty else { return 0 }

        // Sum reclaimable sizes from docker system df output lines
        var total: Int64 = 0
        for line in output.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty,
                  let data = trimmed.data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let reclaimable = json["Reclaimable"] as? String else { continue }
            total += parseDockerSize(reclaimable)
        }
        return total
    }

    private func estimateSimulatorSize() -> Int64 {
        let simPath = "\(NSHomeDirectory())/Library/Developer/CoreSimulator/Devices"
        return folderSize(at: simPath)
    }

    private func parseDockerSize(_ sizeString: String) -> Int64 {
        let cleaned = sizeString.components(separatedBy: " ").first ?? sizeString
        let units: [(String, Int64)] = [
            ("GB", 1_073_741_824), ("MB", 1_048_576),
            ("KB", 1_024), ("B", 1)
        ]
        for (suffix, multiplier) in units {
            if cleaned.hasSuffix(suffix),
               let value = Double(cleaned.dropLast(suffix.count)) {
                return Int64(value * Double(multiplier))
            }
        }
        return 0
    }

    private func runShell(_ command: String) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/bash")
            process.arguments = ["-c", command]

            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = Pipe()

            do {
                try process.run()
                process.waitUntilExit()
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""
                continuation.resume(returning: output)
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}
