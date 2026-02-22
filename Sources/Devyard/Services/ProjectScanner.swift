import Foundation

// MARK: - ProjectScanner

actor ProjectScanner {
    static let shared = ProjectScanner()

    private let agentConfigFiles: [(AgentConfig, String)] = [
        (.claudeMd, "CLAUDE.md"),
        (.cursorrules, ".cursorrules"),
        (.cursorRulesDir, ".cursor/rules"),
        (.devyardJson, ".devyard.json"),
        (.agentsMd, "AGENTS.md"),
        (.copilotInstructions, ".github/copilot-instructions.md"),
    ]

    func scan(folder: URL, existingProjects: [Project]) async -> [Project] {
        let fm = FileManager.default

        guard let contents = try? fm.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }

        let subdirs = contents.filter { url in
            var isDir: ObjCBool = false
            fm.fileExists(atPath: url.path, isDirectory: &isDir)
            return isDir.boolValue
        }

        var projects: [Project] = []

        await withTaskGroup(of: Project?.self) { group in
            for dir in subdirs {
                group.addTask {
                    await self.scanProject(at: dir, existingProjects: existingProjects)
                }
            }

            for await result in group {
                if let project = result {
                    projects.append(project)
                }
            }
        }

        return projects
    }

    // MARK: - Single Project

    private func scanProject(at url: URL, existingProjects: [Project]) async -> Project? {
        let fm = FileManager.default
        let name = url.lastPathComponent

        // Skip obviously non-project directories
        let skipNames: Set<String> = ["node_modules", ".git", ".build", "dist", "build"]
        guard !skipNames.contains(name) else { return nil }

        // Check for existing project to preserve id and favorites
        let existing = existingProjects.first { $0.url == url }

        // Detect agent configs
        var agentConfigs = Set<AgentConfig>()
        for (config, relativePath) in agentConfigFiles {
            let configURL = url.appendingPathComponent(relativePath)
            if fm.fileExists(atPath: configURL.path) {
                agentConfigs.insert(config)
            }
        }

        // Parse .devyard.json if present
        var devyardConfig: DevyardConfig?
        if agentConfigs.contains(.devyardJson) {
            let configURL = url.appendingPathComponent(".devyard.json")
            if let data = try? Data(contentsOf: configURL),
               let config = try? JSONDecoder().decode(DevyardConfig.self, from: data) {
                devyardConfig = config
            }
        }

        // Detect languages
        async let languagesTask = LanguageDetector.shared.detect(at: url)

        // Get git info (only if .git exists)
        var gitInfo: GitInfo?
        let gitDir = url.appendingPathComponent(".git")
        if fm.fileExists(atPath: gitDir.path) {
            gitInfo = await GitService.shared.getInfo(at: url)
        }

        let languages = await languagesTask
        let devCommand = detectDevCommand(at: url)

        return Project(
            id: existing?.id ?? UUID(),
            url: url,
            name: name,
            languages: languages,
            gitInfo: gitInfo,
            agentConfigs: agentConfigs,
            devyardConfig: devyardConfig,
            isFavorite: existing?.isFavorite ?? false,
            runningPort: nil,
            lastScanned: Date(),
            detectedDevCommand: devCommand
        )
    }

    // MARK: - Dev Command Detection

    private func detectDevCommand(at url: URL) -> String? {
        let fm = FileManager.default

        // package.json — most common case
        let packageJsonURL = url.appendingPathComponent("package.json")
        if let data = try? Data(contentsOf: packageJsonURL),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let scripts = json["scripts"] as? [String: String] {
            let pm = packageManager(at: url)
            // Prefer "dev", then "start", then "serve", then "develop"
            for script in ["dev", "start", "serve", "develop"] {
                if scripts[script] != nil {
                    return script == "start" ? "\(pm) start" : "\(pm) run \(script)"
                }
            }
        }

        // Cargo.toml (Rust)
        if fm.fileExists(atPath: url.appendingPathComponent("Cargo.toml").path) {
            return "cargo run"
        }

        // go.mod (Go)
        if fm.fileExists(atPath: url.appendingPathComponent("go.mod").path) {
            return "go run ."
        }

        // Makefile with a "dev" or "run" target
        let makefileURL = url.appendingPathComponent("Makefile")
        if let makefile = try? String(contentsOf: makefileURL, encoding: .utf8) {
            for target in ["dev", "run", "serve", "start"] {
                // Match "target:" at start of line
                if makefile.contains("\n\(target):") || makefile.hasPrefix("\(target):") {
                    return "make \(target)"
                }
            }
        }

        // Python — Django / FastAPI / Flask heuristics
        if fm.fileExists(atPath: url.appendingPathComponent("manage.py").path) {
            return "python manage.py runserver"
        }
        if fm.fileExists(atPath: url.appendingPathComponent("pyproject.toml").path) ||
           fm.fileExists(atPath: url.appendingPathComponent("requirements.txt").path) {
            // Check main.py as common FastAPI/Flask entry
            if fm.fileExists(atPath: url.appendingPathComponent("main.py").path) {
                return "python main.py"
            }
            return "python -m uvicorn main:app --reload"
        }

        // Package.swift (Swift, e.g. Vapor)
        if fm.fileExists(atPath: url.appendingPathComponent("Package.swift").path) {
            return "swift run"
        }

        // Gemfile (Ruby / Rails)
        if fm.fileExists(atPath: url.appendingPathComponent("Gemfile").path) {
            if fm.fileExists(atPath: url.appendingPathComponent("config/application.rb").path) {
                return "bundle exec rails server"
            }
        }

        return nil
    }

    private func packageManager(at url: URL) -> String {
        let fm = FileManager.default
        if fm.fileExists(atPath: url.appendingPathComponent("bun.lockb").path) ||
           fm.fileExists(atPath: url.appendingPathComponent("bun.lock").path) { return "bun" }
        if fm.fileExists(atPath: url.appendingPathComponent("pnpm-lock.yaml").path) { return "pnpm" }
        if fm.fileExists(atPath: url.appendingPathComponent("yarn.lock").path) { return "yarn" }
        return "npm"
    }
}
