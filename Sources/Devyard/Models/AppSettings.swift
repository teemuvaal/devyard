import Foundation
import AppKit

// MARK: - SortMode

enum SortMode: String, CaseIterable, Identifiable {
    case lastCommit = "Last Commit"
    case alphabetical = "Alphabetical"
    case favoritesFirst = "Favorites First"

    var id: String { rawValue }
}

// MARK: - FilterMode

enum FilterMode: String, CaseIterable, Identifiable, Hashable {
    case uncommittedChanges = "Changes"
    case hasClaudeMd = "Claude"
    case behindRemote = "Behind"
    case hasRunningServer = "Running"

    var id: String { rawValue }
}

// MARK: - AppSettings

@MainActor
class AppSettings: ObservableObject {
    static let shared = AppSettings()

    private let watchedFoldersKey = "watchedFolderBookmarks"
    private let favoritesKey = "favoriteProjectPaths"

    @Published var watchedFolders: [URL] = []
    @Published var favorites: Set<String> = []

    private init() {
        loadWatchedFolders()
        loadFavorites()
    }

    // MARK: - Watched Folders

    func addWatchedFolder(_ url: URL) {
        guard !watchedFolders.contains(url) else { return }

        // Start accessing security-scoped resource
        _ = url.startAccessingSecurityScopedResource()

        do {
            let bookmark = try url.bookmarkData(
                options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            var bookmarks = loadBookmarkData()
            bookmarks.append(bookmark)
            UserDefaults.standard.set(bookmarks, forKey: watchedFoldersKey)
            watchedFolders.append(url)
        } catch {
            // If security-scoped bookmark fails, store plain path
            var paths = UserDefaults.standard.stringArray(forKey: "watchedFolderPaths") ?? []
            paths.append(url.path)
            UserDefaults.standard.set(paths, forKey: "watchedFolderPaths")
            watchedFolders.append(url)
        }
    }

    func removeWatchedFolder(_ url: URL) {
        watchedFolders.removeAll { $0 == url }
        saveWatchedFolders()
    }

    private func loadWatchedFolders() {
        var resolved: [URL] = []

        // Load from bookmarks
        let bookmarks = loadBookmarkData()
        for bookmarkData in bookmarks {
            var isStale = false
            do {
                let url = try URL(
                    resolvingBookmarkData: bookmarkData,
                    options: .withSecurityScope,
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )
                _ = url.startAccessingSecurityScopedResource()
                resolved.append(url)
            } catch {
                // Ignore invalid bookmarks
            }
        }

        // Load from plain paths (fallback)
        let paths = UserDefaults.standard.stringArray(forKey: "watchedFolderPaths") ?? []
        for path in paths {
            let url = URL(fileURLWithPath: path)
            if !resolved.contains(url) {
                resolved.append(url)
            }
        }

        // Default to ~/dev if nothing configured
        if resolved.isEmpty {
            let devURL = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("dev")
            if FileManager.default.fileExists(atPath: devURL.path) {
                resolved.append(devURL)
                addWatchedFolder(devURL)
            }
        }

        watchedFolders = resolved
    }

    private func saveWatchedFolders() {
        var bookmarks: [Data] = []
        var paths: [String] = []

        for url in watchedFolders {
            do {
                let bookmark = try url.bookmarkData(
                    options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess],
                    includingResourceValuesForKeys: nil,
                    relativeTo: nil
                )
                bookmarks.append(bookmark)
            } catch {
                paths.append(url.path)
            }
        }

        UserDefaults.standard.set(bookmarks, forKey: watchedFoldersKey)
        UserDefaults.standard.set(paths, forKey: "watchedFolderPaths")
    }

    private func loadBookmarkData() -> [Data] {
        return UserDefaults.standard.array(forKey: watchedFoldersKey) as? [Data] ?? []
    }

    // MARK: - Favorites

    func toggleFavorite(_ project: Project) {
        let path = project.path
        if favorites.contains(path) {
            favorites.remove(path)
        } else {
            favorites.insert(path)
        }
        saveFavorites()
    }

    func isFavorite(_ project: Project) -> Bool {
        favorites.contains(project.path)
    }

    private func loadFavorites() {
        let saved = UserDefaults.standard.stringArray(forKey: favoritesKey) ?? []
        favorites = Set(saved)
    }

    private func saveFavorites() {
        UserDefaults.standard.set(Array(favorites), forKey: favoritesKey)
    }
}
