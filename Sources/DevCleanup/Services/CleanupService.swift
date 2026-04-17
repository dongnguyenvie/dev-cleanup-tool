import Foundation

enum CleanupError: LocalizedError {
    case commandFailed(exitCode: Int32, stderr: String)
    case pathNotFound(String)

    var errorDescription: String? {
        switch self {
        case .commandFailed(let code, let stderr):
            return "Command failed (exit \(code)): \(stderr)"
        case .pathNotFound(let path):
            return "Path not found: \(path)"
        }
    }
}

struct CleanupService {

    func clean(item: CleanupItem) async throws -> Int64 {
        let sizeBeforeClean = item.size

        if let command = item.shellCommand {
            _ = try await runShell(command)
            return sizeBeforeClean
        }

        var freed: Int64 = 0
        for path in item.paths {
            let url = URL(fileURLWithPath: path)
            guard FileManager.default.fileExists(atPath: path) else { continue }

            let analyzer = DiskAnalyzerService()
            let pathSize = analyzer.folderSize(at: path)

            do {
                try FileManager.default.removeItem(at: url)
                freed += pathSize
            } catch {
                throw CleanupError.commandFailed(exitCode: 1, stderr: error.localizedDescription)
            }
        }
        return freed
    }

    // MARK: - Private

    private func runShell(_ command: String) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/bash")
            process.arguments = ["-c", command]

            let stdoutPipe = Pipe()
            let stderrPipe = Pipe()
            process.standardOutput = stdoutPipe
            process.standardError = stderrPipe

            do {
                try process.run()
                process.waitUntilExit()

                let exitCode = process.terminationStatus
                let stdout = String(
                    data: stdoutPipe.fileHandleForReading.readDataToEndOfFile(),
                    encoding: .utf8
                ) ?? ""
                let stderr = String(
                    data: stderrPipe.fileHandleForReading.readDataToEndOfFile(),
                    encoding: .utf8
                ) ?? ""

                if exitCode != 0 {
                    continuation.resume(throwing: CleanupError.commandFailed(exitCode: exitCode, stderr: stderr))
                } else {
                    continuation.resume(returning: stdout)
                }
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}
