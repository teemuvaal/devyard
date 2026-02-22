import Foundation

// MARK: - Language

struct Language: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let color: String

    static let known: [String: Language] = [
        "ts": Language(id: "ts", name: "TypeScript", color: "#3178C6"),
        "tsx": Language(id: "ts", name: "TypeScript", color: "#3178C6"),
        "js": Language(id: "js", name: "JavaScript", color: "#F7DF1E"),
        "jsx": Language(id: "js", name: "JavaScript", color: "#F7DF1E"),
        "mjs": Language(id: "js", name: "JavaScript", color: "#F7DF1E"),
        "cjs": Language(id: "js", name: "JavaScript", color: "#F7DF1E"),
        "py": Language(id: "py", name: "Python", color: "#3572A5"),
        "swift": Language(id: "swift", name: "Swift", color: "#F05138"),
        "rs": Language(id: "rs", name: "Rust", color: "#DEA584"),
        "go": Language(id: "go", name: "Go", color: "#00ADD8"),
        "kt": Language(id: "kt", name: "Kotlin", color: "#7F52FF"),
        "java": Language(id: "java", name: "Java", color: "#B07219"),
        "rb": Language(id: "rb", name: "Ruby", color: "#CC342D"),
        "cs": Language(id: "cs", name: "C#", color: "#178600"),
        "cpp": Language(id: "cpp", name: "C++", color: "#F34B7D"),
        "c": Language(id: "c", name: "C", color: "#555555"),
        "h": Language(id: "c", name: "C", color: "#555555"),
        "css": Language(id: "css", name: "CSS", color: "#563D7C"),
        "scss": Language(id: "css", name: "CSS", color: "#563D7C"),
        "html": Language(id: "html", name: "HTML", color: "#E34C26"),
        "vue": Language(id: "vue", name: "Vue", color: "#41B883"),
        "svelte": Language(id: "svelte", name: "Svelte", color: "#FF3E00"),
        "dart": Language(id: "dart", name: "Dart", color: "#00B4AB"),
        "ex": Language(id: "ex", name: "Elixir", color: "#6E4A7E"),
        "exs": Language(id: "ex", name: "Elixir", color: "#6E4A7E"),
        "clj": Language(id: "clj", name: "Clojure", color: "#DB5855"),
        "hs": Language(id: "hs", name: "Haskell", color: "#5E5086"),
        "lua": Language(id: "lua", name: "Lua", color: "#000080"),
        "sh": Language(id: "sh", name: "Shell", color: "#89E051"),
        "bash": Language(id: "sh", name: "Shell", color: "#89E051"),
        "zsh": Language(id: "sh", name: "Shell", color: "#89E051"),
        "json": Language(id: "json", name: "JSON", color: "#292929"),
        "yaml": Language(id: "yaml", name: "YAML", color: "#CB171E"),
        "yml": Language(id: "yaml", name: "YAML", color: "#CB171E"),
        "toml": Language(id: "toml", name: "TOML", color: "#9C4121"),
        "md": Language(id: "md", name: "Markdown", color: "#083FA1"),
        "mdx": Language(id: "md", name: "Markdown", color: "#083FA1"),
    ]
}

// MARK: - AgentConfig

enum AgentConfig: String, CaseIterable, Codable, Hashable {
    case claudeMd = "CLAUDE.md"
    case cursorrules = ".cursorrules"
    case cursorRulesDir = ".cursor/rules"
    case devyardJson = ".devyard.json"
    case agentsMd = "AGENTS.md"
    case copilotInstructions = ".github/copilot-instructions.md"

    var displayName: String {
        switch self {
        case .claudeMd: return "claude"
        case .cursorrules, .cursorRulesDir: return "cursor"
        case .devyardJson: return "devyard"
        case .agentsMd: return "agents"
        case .copilotInstructions: return "copilot"
        }
    }

    var badgeColor: String {
        switch self {
        case .claudeMd: return "#F0A500"
        case .cursorrules, .cursorRulesDir: return "#00B4AB"
        case .devyardJson: return "#7F52FF"
        case .agentsMd: return "#3572A5"
        case .copilotInstructions: return "#89E051"
        }
    }
}

// MARK: - DevyardConfig

struct Deployment: Codable, Identifiable {
    let id: String
    let name: String
    let url: String
}

struct DevyardConfig: Codable {
    var name: String?
    var description: String?
    var tags: [String]
    var deployments: [Deployment]
    var devCommand: String?   // override auto-detected dev server command

    init(name: String? = nil, description: String? = nil, tags: [String] = [], deployments: [Deployment] = [], devCommand: String? = nil) {
        self.name = name
        self.description = description
        self.tags = tags
        self.deployments = deployments
        self.devCommand = devCommand
    }
}

// MARK: - GitInfo

struct GitInfo {
    var branch: String
    var isDirty: Bool
    var lastCommitDate: Date?
    var lastCommitMessage: String
    var recentCommits: [String]
    var aheadCount: Int
    var behindCount: Int
    var hasRemote: Bool

    var statusDescription: String {
        var parts: [String] = []
        if isDirty { parts.append("● dirty") }
        if aheadCount > 0 { parts.append("\(aheadCount)↑") }
        if behindCount > 0 { parts.append("\(behindCount)↓ behind") }
        if parts.isEmpty { parts.append("clean") }
        return parts.joined(separator: " · ")
    }

    var relativeLastCommit: String {
        guard let date = lastCommitDate else { return "unknown" }
        return date.relativeDescription
    }
}

// MARK: - Project

struct Project: Identifiable {
    let id: UUID
    var url: URL
    var name: String
    var languages: [Language]
    var gitInfo: GitInfo?
    var agentConfigs: Set<AgentConfig>
    var devyardConfig: DevyardConfig?
    var isFavorite: Bool
    var runningPort: Int?
    var lastScanned: Date
    var detectedDevCommand: String?   // set by ProjectScanner

    var displayName: String {
        devyardConfig?.name ?? name
    }

    var description: String? {
        devyardConfig?.description
    }

    var path: String {
        url.path(percentEncoded: false)
    }

    /// The command that will actually be run — config override wins.
    var effectiveDevCommand: String? {
        devyardConfig?.devCommand ?? detectedDevCommand
    }
}

// MARK: - Date Extension

extension Date {
    var relativeDescription: String {
        let now = Date()
        let diff = now.timeIntervalSince(self)

        if diff < 60 { return "just now" }
        if diff < 3600 { return "\(Int(diff / 60))m ago" }
        if diff < 86400 { return "\(Int(diff / 3600))h ago" }
        if diff < 604800 { return "\(Int(diff / 86400))d ago" }
        if diff < 2592000 { return "\(Int(diff / 604800))w ago" }
        return "\(Int(diff / 2592000))mo ago"
    }
}
