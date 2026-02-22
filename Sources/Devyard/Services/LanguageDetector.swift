import Foundation

// MARK: - LanguageDetector

actor LanguageDetector {
    static let shared = LanguageDetector()

    private let skipDirectories: Set<String> = [
        "node_modules", ".git", ".build", ".swiftpm", "dist", "build",
        ".next", ".nuxt", "__pycache__", ".pytest_cache", "target",
        ".cargo", "vendor", "Pods", ".cocoapods", "DerivedData",
        ".gradle", ".idea", ".vscode", "coverage", ".nyc_output",
        "venv", ".venv", "env", ".env"
    ]

    func detect(at url: URL, maxDepth: Int = 3) async -> [Language] {
        var counts: [String: Int] = [:]
        await walk(url: url, depth: 0, maxDepth: maxDepth, counts: &counts)

        // Merge by language id (e.g., ts and tsx both map to TypeScript)
        var languageCounts: [String: (Language, Int)] = [:]
        for (ext, count) in counts {
            guard let lang = Language.known[ext] else { continue }
            if let existing = languageCounts[lang.id] {
                languageCounts[lang.id] = (existing.0, existing.1 + count)
            } else {
                languageCounts[lang.id] = (lang, count)
            }
        }

        // Sort by count, take top 4
        let sorted = languageCounts.values
            .sorted { $0.1 > $1.1 }
            .prefix(4)
            .map { $0.0 }

        return Array(sorted)
    }

    private func walk(url: URL, depth: Int, maxDepth: Int, counts: inout [String: Int]) async {
        guard depth <= maxDepth else { return }

        let fm = FileManager.default
        guard let contents = try? fm.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: [.isDirectoryKey, .isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else { return }

        for item in contents {
            let name = item.lastPathComponent

            var isDir: ObjCBool = false
            fm.fileExists(atPath: item.path, isDirectory: &isDir)

            if isDir.boolValue {
                if !skipDirectories.contains(name) {
                    await walk(url: item, depth: depth + 1, maxDepth: maxDepth, counts: &counts)
                }
            } else {
                let ext = item.pathExtension.lowercased()
                if Language.known[ext] != nil {
                    counts[ext, default: 0] += 1
                }
            }
        }
    }
}
