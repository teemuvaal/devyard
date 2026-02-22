import SwiftUI

struct MenuBarView: View {
    @Environment(AppViewModel.self) private var vm
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        VStack(spacing: 0) {
            // Header
            menuHeader

            Divider()
                .background(Color.dyBorder)

            // Project list (top 10)
            if vm.projects.isEmpty && vm.isScanning {
                loadingRow
            } else if vm.projects.isEmpty {
                emptyRow
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(topProjects) { project in
                            menuProjectRow(project)
                            Divider()
                                .background(Color.dyBorder)
                                .padding(.leading, 28)
                        }
                    }
                }
                .frame(maxHeight: 340)
            }

            Divider()
                .background(Color.dyBorder)

            // Footer
            menuFooter
        }
        .frame(width: 320)
        .background(Color.dyBackground)
    }

    // MARK: - Top Projects

    private var topProjects: [Project] {
        let sorted = vm.projects.sorted { lhs, rhs in
            if lhs.isFavorite != rhs.isFavorite { return lhs.isFavorite }
            let lDate = lhs.gitInfo?.lastCommitDate ?? .distantPast
            let rDate = rhs.gitInfo?.lastCommitDate ?? .distantPast
            return lDate > rDate
        }
        return Array(sorted.prefix(12))
    }

    // MARK: - Header

    private var menuHeader: some View {
        HStack {
            HStack(spacing: 6) {
                Image(systemName: "folder.badge.gearshape")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.dyAccent)
                Text("devyard")
                    .font(.dyHeadline)
                    .foregroundStyle(Color.dyText)
            }

            Spacer()

            // Scanning indicator
            if vm.isScanning {
                ProgressView()
                    .progressViewStyle(.circular)
                    .controlSize(.mini)
                    .tint(Color.dyAccent)
            } else {
                Button(action: { Task { await vm.scan() } }) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.dyMuted)
                }
                .buttonStyle(.plain)
            }

            Button(action: { openWindow(id: "main") }) {
                Text("Open")
                    .font(.dyCaption)
            }
            .buttonStyle(DevyardButtonStyle(variant: .primary))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    // MARK: - Project Row

    private func menuProjectRow(_ project: Project) -> some View {
        Button(action: {
            vm.selectedProjectID = project.id
            openWindow(id: "main")
        }) {
            HStack(alignment: .top, spacing: 8) {
                // Favorite indicator
                if project.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(Color.dyAccent)
                        .padding(.top, 2)
                } else {
                    Spacer()
                        .frame(width: 12)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(project.displayName)
                            .font(.dyFootnote)
                            .foregroundStyle(Color.dyText)
                            .lineLimit(1)

                        Spacer()

                        HStack(spacing: 4) {
                            // Language badges (top 2)
                            ForEach(project.languages.prefix(2)) { lang in
                                Text("[\(abbrev(lang.name))]")
                                    .font(.dyCaption2)
                                    .foregroundStyle(Color(hex: lang.color))
                            }

                            if let date = project.gitInfo?.lastCommitDate {
                                Text(date.relativeDescription)
                                    .font(.dyCaption2)
                                    .foregroundStyle(Color.dyMuted)
                            }
                        }
                    }

                    // Git branch + status
                    if let git = project.gitInfo {
                        HStack(spacing: 4) {
                            Text(git.branch)
                                .font(.dyCaption2)
                                .foregroundStyle(Color.dyMuted)
                            Text("·")
                                .font(.dyCaption2)
                                .foregroundStyle(Color.dyMuted)
                            GitStatusBadge(gitInfo: git)
                        }
                    }

                    // Running port
                    if let port = project.runningPort {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Color.dySuccess)
                                .frame(width: 5, height: 5)
                            Text(":\(port)")
                                .font(.dyCaption2)
                                .foregroundStyle(Color.dySuccess)
                        }
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            if let cmd = project.effectiveDevCommand {
                Button("Run Dev Server (\(cmd))") { vm.runDevServer(project) }
                Divider()
            }
            Button("Open Claude Code") { vm.openInClaudeCode(project) }
            Button("Open Cursor") { vm.openInCursor(project) }
            Button("Open in Ghostty") { vm.openInGhostty(project: project) }
            Button("Reveal in Finder") { vm.openInFinder(project) }
            Divider()
            Button(project.isFavorite ? "Unfavorite" : "Favorite") {
                vm.toggleFavorite(project)
            }
        }
    }

    // MARK: - States

    private var loadingRow: some View {
        HStack {
            ProgressView()
                .progressViewStyle(.circular)
                .controlSize(.small)
                .tint(Color.dyAccent)
            Text("Scanning...")
                .font(.dyCaption)
                .foregroundStyle(Color.dyMuted)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var emptyRow: some View {
        Text("No projects found")
            .font(.dyCaption)
            .foregroundStyle(Color.dyMuted)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Footer

    private var menuFooter: some View {
        HStack {
            Button(action: { vm.addFolder() }) {
                HStack(spacing: 4) {
                    Image(systemName: "plus")
                        .font(.system(size: 10))
                    Text("Add Folder")
                }
                .font(.dyCaption)
            }
            .buttonStyle(DevyardButtonStyle(variant: .ghost))

            Spacer()

            if let count = vm.projects.count as Int?, count > 0 {
                Text("\(count) projects")
                    .font(.dyCaption2)
                    .foregroundStyle(Color.dyMuted)
            }

            Spacer()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(DevyardButtonStyle(variant: .ghost))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }

    // MARK: - Helpers

    private func abbrev(_ name: String) -> String {
        switch name {
        case "TypeScript": return "TS"
        case "JavaScript": return "JS"
        case "Python": return "PY"
        case "Swift": return "SW"
        case "Rust": return "RS"
        case "Go": return "GO"
        case "Ruby": return "RB"
        default: return String(name.prefix(2)).uppercased()
        }
    }
}
