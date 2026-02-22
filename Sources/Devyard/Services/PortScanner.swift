import Foundation

// MARK: - PortScanner

actor PortScanner {
    static let shared = PortScanner()

    private let devPorts: Set<Int> = [3000, 3001, 4200, 5173, 8000, 8080, 8888, 9000]

    struct RunningServer {
        let port: Int
        let pid: Int
        let command: String
    }

    func scan() async -> [RunningServer] {
        let output = await runLsof()
        return parse(output: output)
    }

    func findPortForProject(at url: URL) async -> Int? {
        let servers = await scan()
        guard !servers.isEmpty else { return nil }

        // Try to match by checking process working directories
        for server in servers {
            if let cwd = await getWorkingDirectory(pid: server.pid) {
                if cwd.hasPrefix(url.path) || url.path.hasPrefix(cwd) {
                    return server.port
                }
            }
        }

        return nil
    }

    // MARK: - Private

    private func runLsof() async -> String {
        await withCheckedContinuation { continuation in
            let process = Process()
            let pipe = Pipe()

            process.executableURL = URL(fileURLWithPath: "/usr/sbin/lsof")
            process.arguments = ["-i", "-P", "-n"]
            process.standardOutput = pipe
            process.standardError = Pipe()

            do {
                try process.run()
                process.waitUntilExit()
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""
                continuation.resume(returning: output)
            } catch {
                continuation.resume(returning: "")
            }
        }
    }

    private func parse(output: String) -> [RunningServer] {
        var results: [RunningServer] = []
        var seen = Set<Int>()

        for line in output.split(separator: "\n") {
            let str = String(line)
            guard str.contains("LISTEN") else { continue }

            let parts = str.split(separator: " ", omittingEmptySubsequences: true)
            guard parts.count >= 9 else { continue }

            let command = String(parts[0])
            guard let pid = Int(String(parts[1])) else { continue }

            // Parse port from address like "*:3000" or "127.0.0.1:3000"
            let addressPart = String(parts[8])
            guard let colonRange = addressPart.range(of: ":", options: .backwards) else { continue }
            let portStr = String(addressPart[colonRange.upperBound...])
            guard let port = Int(portStr), devPorts.contains(port), !seen.contains(port) else { continue }

            seen.insert(port)
            results.append(RunningServer(port: port, pid: pid, command: command))
        }

        return results
    }

    private func getWorkingDirectory(pid: Int) async -> String? {
        await withCheckedContinuation { continuation in
            let process = Process()
            let pipe = Pipe()

            process.executableURL = URL(fileURLWithPath: "/usr/sbin/lsof")
            process.arguments = ["-a", "-d", "cwd", "-p", "\(pid)", "-Fn"]
            process.standardOutput = pipe
            process.standardError = Pipe()

            do {
                try process.run()
                process.waitUntilExit()
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? ""

                // lsof -Fn outputs lines like "n/path/to/dir"
                for line in output.split(separator: "\n") {
                    let s = String(line)
                    if s.hasPrefix("n") {
                        continuation.resume(returning: String(s.dropFirst()))
                        return
                    }
                }
                continuation.resume(returning: nil)
            } catch {
                continuation.resume(returning: nil)
            }
        }
    }
}
