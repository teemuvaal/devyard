import SwiftUI

struct MainWindowView: View {
    @Environment(AppViewModel.self) private var vm

    var body: some View {
        NavigationSplitView {
            SidebarView()
                .navigationSplitViewColumnWidth(min: 140, ideal: 160, max: 200)
        } content: {
            ProjectListView()
                .navigationSplitViewColumnWidth(min: 260, ideal: 300, max: 400)
                .toolbar {
                    toolbarContent
                }
        } detail: {
            if let project = vm.selectedProject {
                ProjectDetailView(project: project)
            } else {
                emptyDetail
            }
        }
        .navigationTitle("")
        .frame(minWidth: 800, minHeight: 500)
        .background(Color.dyBackground)
        .onKeyPress(.return) {
            if let project = vm.selectedProject {
                vm.openInClaudeCode(project)
                return .handled
            }
            return .ignored
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            HStack(spacing: 6) {
                Image(systemName: "folder.badge.gearshape")
                    .foregroundStyle(Color.dyAccent)
                Text("devyard")
                    .font(.dyHeadline)
                    .foregroundStyle(Color.dyText)
            }
        }

        ToolbarItem(placement: .primaryAction) {
            HStack(spacing: 8) {
                // Scan status
                if vm.isScanning {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .controlSize(.small)
                        .tint(Color.dyAccent)
                } else if let date = vm.lastScanDate {
                    Text("Updated \(date.relativeDescription)")
                        .font(.dyCaption2)
                        .foregroundStyle(Color.dyMuted)
                }

                // Refresh button
                Button(action: { Task { await vm.scan() } }) {
                    Image(systemName: "arrow.clockwise")
                        .foregroundStyle(Color.dyMuted)
                }
                .buttonStyle(.plain)
                .keyboardShortcut("r", modifiers: .command)
                .help("Refresh (⌘R)")
            }
        }
    }

    // MARK: - Empty Detail

    private var emptyDetail: some View {
        VStack(spacing: 12) {
            Image(systemName: "folder.badge.gearshape")
                .font(.system(size: 48))
                .foregroundStyle(Color.dyAccent.opacity(0.4))

            Text("devyard")
                .font(.dyTitle)
                .foregroundStyle(Color.dyText)

            Text("Select a project to view details")
                .font(.dyFootnote)
                .foregroundStyle(Color.dyMuted)

            HStack(spacing: 16) {
                shortcutHint("⌘O", "Claude Code")
                shortcutHint("⌘R", "Refresh")
                shortcutHint("⌘F", "Search")
            }
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.dyBackground)
    }

    private func shortcutHint(_ keys: String, _ label: String) -> some View {
        VStack(spacing: 3) {
            Text(keys)
                .font(.dyCaption2)
                .foregroundStyle(Color.dyAccent)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.dyAccent.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 3))
            Text(label)
                .font(.dyCaption2)
                .foregroundStyle(Color.dyMuted)
        }
    }
}
