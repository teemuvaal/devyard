import Foundation
import AppKit
import SwiftUI

// MARK: - AppViewModel

@MainActor
@Observable
class AppViewModel {
    // MARK: - State

    var projects: [Project] = []
    var searchText: String = ""
    var sortMode: SortMode = .lastCommit
    var activeFilters: Set<FilterMode> = []
    var selectedProjectID: UUID?
    var isScanning: Bool = false
    var lastScanDate: Date?
    var scanError: String?

    var selectedFolder: URL? {
        AppSettings.shared.watchedFolders.first
    }

    // MARK: - Computed

    var filteredProjects: [Project] {
        var result = projects

        // Apply search
        if !searchText.isEmpty {
            let query = searchText.lowercased()
            result = result.filter { $0.displayName.lowercased().contains(query) }
        }

        // Apply filters
        for filter in activeFilters {
            switch filter {
            case .uncommittedChanges:
                result = result.filter { $0.gitInfo?.isDirty == true }
            case .hasClaudeMd:
                result = result.filter { $0.agentConfigs.contains(.claudeMd) }
            case .behindRemote:
                result = result.filter { ($0.gitInfo?.behindCount ?? 0) > 0 }
            case .hasRunningServer:
                result = result.filter { $0.runningPort != nil }
            }
        }

        // Apply sort
        switch sortMode {
        case .lastCommit:
            result = result.sorted { lhs, rhs in
                let lDate = lhs.gitInfo?.lastCommitDate ?? .distantPast
                let rDate = rhs.gitInfo?.lastCommitDate ?? .distantPast
                return lDate > rDate
            }
        case .alphabetical:
            result = result.sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
        case .favoritesFirst:
            result = result.sorted { lhs, rhs in
                if lhs.isFavorite != rhs.isFavorite { return lhs.isFavorite }
                let lDate = lhs.gitInfo?.lastCommitDate ?? .distantPast
                let rDate = rhs.gitInfo?.lastCommitDate ?? .distantPast
                return lDate > rDate
            }
        }

        return result
    }

    var selectedProject: Project? {
        guard let id = selectedProjectID else { return nil }
        return projects.first { $0.id == id }
    }

    // MARK: - Refresh timer

    private var refreshTask: Task<Void, Never>?

    init() {
        startAutoRefresh()
    }

    private func startAutoRefresh() {
        refreshTask = Task { [weak self] in
            // Initial scan
            await self?.scan()

            // Refresh every 60s
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 60_000_000_000)
                await self?.scan()
            }
        }
    }

    // MARK: - Scanning

    func scan() async {
        guard !isScanning else { return }
        isScanning = true
        scanError = nil

        let folders = AppSettings.shared.watchedFolders
        var allProjects: [Project] = []

        for folder in folders {
            let scanned = await ProjectScanner.shared.scan(folder: folder, existingProjects: projects)
            allProjects.append(contentsOf: scanned)
        }

        // Update favorite status from settings
        let settings = AppSettings.shared
        for i in allProjects.indices {
            allProjects[i].isFavorite = settings.isFavorite(allProjects[i])
        }

        // Detect running ports
        for i in allProjects.indices {
            allProjects[i].runningPort = await PortScanner.shared.findPortForProject(at: allProjects[i].url)
        }

        projects = allProjects
        lastScanDate = Date()
        isScanning = false
    }

    // MARK: - Folder Management

    func addFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.message = "Choose a folder containing your projects"
        panel.prompt = "Add Folder"

        if panel.runModal() == .OK, let url = panel.url {
            AppSettings.shared.addWatchedFolder(url)
            Task {
                await scan()
            }
        }
    }

    func removeFolder(_ url: URL) {
        AppSettings.shared.removeWatchedFolder(url)
        projects.removeAll { $0.url.path.hasPrefix(url.path) }
    }

    // MARK: - Project Actions

    func toggleFavorite(_ project: Project) {
        AppSettings.shared.toggleFavorite(project)
        if let index = projects.firstIndex(where: { $0.id == project.id }) {
            projects[index].isFavorite = AppSettings.shared.isFavorite(project)
        }
    }

    func openInClaudeCode(_ project: Project) {
        let candidates = [
            "/opt/homebrew/bin/claude",
            "/usr/local/bin/claude",
            "/usr/bin/claude",
        ]

        for path in candidates {
            if FileManager.default.fileExists(atPath: path) {
                launchProcess(executable: path, arguments: [project.path])
                return
            }
        }

        // Fallback: open via shell to use PATH
        launchProcess(executable: "/bin/zsh", arguments: ["-c", "claude \"\(project.path)\""])
    }

    func openInCursor(_ project: Project) {
        let candidates = [
            "/opt/homebrew/bin/cursor",
            "/usr/local/bin/cursor",
            "/Applications/Cursor.app/Contents/MacOS/Cursor",
        ]

        for path in candidates {
            if FileManager.default.fileExists(atPath: path) {
                launchProcess(executable: path, arguments: [project.path])
                return
            }
        }

        // Try open command
        NSWorkspace.shared.open(
            [project.url],
            withApplicationAt: URL(fileURLWithPath: "/Applications/Cursor.app"),
            configuration: NSWorkspace.OpenConfiguration()
        )
    }

    func openInVSCode(_ project: Project) {
        let candidates = [
            "/opt/homebrew/bin/code",
            "/usr/local/bin/code",
        ]
        for path in candidates {
            if FileManager.default.fileExists(atPath: path) {
                launchProcess(executable: path, arguments: [project.path])
                return
            }
        }
    }

    func runDevServer(_ project: Project) {
        let command = project.effectiveDevCommand ?? "echo 'No dev command detected for this project'"
        openInGhostty(project: project, command: command)
    }

    func openInGhostty(project: Project, command: String? = nil) {
        let ghosttyPaths = [
            "/Applications/Ghostty.app/Contents/MacOS/ghostty",
            "/opt/homebrew/bin/ghostty",
            "/usr/local/bin/ghostty",
        ]

        let shell = ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh"

        if let ghosttyPath = ghosttyPaths.first(where: { FileManager.default.fileExists(atPath: $0) }) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: ghosttyPath)

            if let command {
                // Run command and then drop into interactive shell so the window stays open
                process.arguments = [
                    "--working-directory=\(project.path)",
                    "-e", shell, "-c", "\(command); exec \(shell)"
                ]
            } else {
                process.arguments = ["--working-directory=\(project.path)"]
            }

            try? process.run()
        } else {
            // Ghostty not found — fall back to Terminal.app
            if let command {
                let escaped = command.replacingOccurrences(of: "\\", with: "\\\\")
                                     .replacingOccurrences(of: "\"", with: "\\\"")
                let script = """
                tell application "Terminal"
                    activate
                    do script "cd \(project.path) && \(escaped)"
                end tell
                """
                runAppleScript(script)
            } else {
                openInTerminal(project)
            }
        }
    }

    func openInTerminal(_ project: Project) {
        let script = """
        tell application "Terminal"
            activate
            if (count windows) = 0 then
                do script "cd \(project.path)"
            else
                tell front window
                    do script "cd \(project.path)"
                end tell
            end if
        end tell
        """
        runAppleScript(script)
    }

    func openInFinder(_ project: Project) {
        NSWorkspace.shared.open(project.url)
    }

    func pullLatest(_ project: Project) async {
        _ = await GitService.shared.pull(at: project.url)
        // Refresh git info for this project
        if let newGitInfo = await GitService.shared.getInfo(at: project.url),
           let index = projects.firstIndex(where: { $0.id == project.id }) {
            projects[index].gitInfo = newGitInfo
        }
    }

    func fetchRemote(_ project: Project) async {
        _ = await GitService.shared.fetch(at: project.url)
        if let newGitInfo = await GitService.shared.getInfo(at: project.url),
           let index = projects.firstIndex(where: { $0.id == project.id }) {
            projects[index].gitInfo = newGitInfo
        }
    }

    // MARK: - Helpers

    private func launchProcess(executable: String, arguments: [String]) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        try? process.run()
    }

    private func runAppleScript(_ script: String) {
        var error: NSDictionary?
        NSAppleScript(source: script)?.executeAndReturnError(&error)
    }
}
