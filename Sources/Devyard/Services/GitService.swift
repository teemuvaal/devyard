import Foundation

// MARK: - GitService

actor GitService {
    static let shared = GitService()

    private let gitPath: String = {
        // Try common git locations
        let candidates = ["/usr/bin/git", "/opt/homebrew/bin/git", "/usr/local/bin/git"]
        return candidates.first { FileManager.default.fileExists(atPath: $0) } ?? "/usr/bin/git"
    }()

    // MARK: - Shell Runner

    func run(_ args: [String], at url: URL) async -> String {
        await withCheckedContinuation { continuation in
            let process = Process()
            let pipe = Pipe()

            process.executableURL = URL(fileURLWithPath: gitPath)
            process.arguments = args
            process.currentDirectoryURL = url
            process.standardOutput = pipe
            process.standardError = Pipe() // swallow stderr

            do {
                try process.run()
                process.waitUntilExit()
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                continuation.resume(returning: output)
            } catch {
                continuation.resume(returning: "")
            }
        }
    }

    // MARK: - Git Info

    func getInfo(at url: URL) async -> GitInfo? {
        // Check if it's actually a git repo
        let topLevel = await run(["rev-parse", "--show-toplevel"], at: url)
        guard !topLevel.isEmpty else { return nil }

        async let branchTask = run(["branch", "--show-current"], at: url)
        async let statusTask = run(["status", "--porcelain"], at: url)
        async let logTask = run(["log", "--pretty=format:%H|%s|%ct", "-5"], at: url)
        async let remoteTask = run(["remote"], at: url)

        let branch = await branchTask
        let statusOutput = await statusTask
        let logOutput = await logTask
        let remote = await remoteTask

        let hasRemote = !remote.isEmpty
        let isDirty = !statusOutput.isEmpty

        // Parse log
        let logLines = logOutput.split(separator: "\n", omittingEmptySubsequences: true)
        var lastCommitDate: Date?
        var lastCommitMessage = ""
        var recentCommits: [String] = []

        for (index, line) in logLines.enumerated() {
            let parts = line.split(separator: "|", maxSplits: 2)
            guard parts.count == 3 else { continue }
            let message = String(parts[1])
            let timestamp = TimeInterval(String(parts[2])) ?? 0

            if index == 0 {
                lastCommitDate = Date(timeIntervalSince1970: timestamp)
                lastCommitMessage = message
            }
            if index < 3 {
                recentCommits.append(message)
            }
        }

        // Ahead/behind counts
        var aheadCount = 0
        var behindCount = 0

        if hasRemote {
            // Fetch quietly first to get up-to-date remote info (non-blocking)
            let remoteName = remote.split(separator: "\n").first.map(String.init) ?? "origin"
            let remoteBranch = "\(remoteName)/\(branch)"
            let aheadOutput = await run(["rev-list", "--count", "\(remoteBranch)..HEAD"], at: url)
            let behindOutput = await run(["rev-list", "--count", "HEAD..\(remoteBranch)"], at: url)
            aheadCount = Int(aheadOutput) ?? 0
            behindCount = Int(behindOutput) ?? 0
        }

        return GitInfo(
            branch: branch.isEmpty ? "HEAD" : branch,
            isDirty: isDirty,
            lastCommitDate: lastCommitDate,
            lastCommitMessage: lastCommitMessage,
            recentCommits: recentCommits,
            aheadCount: aheadCount,
            behindCount: behindCount,
            hasRemote: hasRemote
        )
    }

    // MARK: - Git Actions

    func pull(at url: URL) async -> String {
        await run(["pull"], at: url)
    }

    func fetch(at url: URL) async -> String {
        await run(["fetch", "--all", "--prune"], at: url)
    }
}
