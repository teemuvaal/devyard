import SwiftUI

struct ProjectDetailView: View {
    let project: Project
    @Environment(AppViewModel.self) private var vm

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                headerSection

                Divider()
                    .background(Color.dyBorder)

                // Git info
                if let git = project.gitInfo {
                    gitSection(git)
                    Divider().background(Color.dyBorder)
                }

                // Languages
                if !project.languages.isEmpty {
                    languagesSection

                    Divider().background(Color.dyBorder)
                }

                // Agent Configs
                if !project.agentConfigs.isEmpty {
                    agentConfigsSection

                    Divider().background(Color.dyBorder)
                }

                // Running server
                if let port = project.runningPort {
                    serverSection(port: port)
                    Divider().background(Color.dyBorder)
                }

                // Deployments
                if let config = project.devyardConfig, !config.deployments.isEmpty {
                    deploymentsSection(config.deployments)
                    Divider().background(Color.dyBorder)
                }

                // Actions
                actionsSection

                Spacer()
            }
            .padding(16)
        }
        .background(Color.dyBackground)
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(project.displayName)
                    .font(.dyTitle)
                    .foregroundStyle(Color.dyText)

                Spacer()

                Button(action: { vm.toggleFavorite(project) }) {
                    Image(systemName: project.isFavorite ? "star.fill" : "star")
                        .foregroundStyle(project.isFavorite ? Color.dyAccent : Color.dyMuted)
                }
                .buttonStyle(.plain)
            }

            Text(project.path)
                .font(.dyCaption)
                .foregroundStyle(Color.dyMuted)
                .lineLimit(2)

            if let desc = project.description {
                Text(desc)
                    .font(.dyFootnote)
                    .foregroundStyle(Color.dyText.opacity(0.7))
                    .padding(.top, 2)
            }
        }
    }

    // MARK: - Git

    private func gitSection(_ git: GitInfo) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("GIT")

            infoRow("branch", git.branch)
            infoRow("status", git.statusDescription)

            if let date = git.lastCommitDate {
                infoRow("last commit", date.relativeDescription)
            }

            if !git.lastCommitMessage.isEmpty {
                infoRow("message", git.lastCommitMessage)
                    .lineLimit(2)
            }

            if !git.recentCommits.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Text("recent")
                        .font(.dyCaption2)
                        .foregroundStyle(Color.dyMuted)

                    ForEach(git.recentCommits, id: \.self) { commit in
                        HStack(alignment: .top, spacing: 6) {
                            Text("·")
                                .font(.dyCaption)
                                .foregroundStyle(Color.dyMuted)
                            Text(commit)
                                .font(.dyCaption)
                                .foregroundStyle(Color.dyText.opacity(0.7))
                                .lineLimit(1)
                        }
                    }
                }
                .padding(.top, 2)
            }
        }
    }

    // MARK: - Languages

    private var languagesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("LANGUAGES")
            FlowLayout(spacing: 4) {
                ForEach(project.languages) { lang in
                    LanguageBadge(language: lang)
                }
            }
        }
    }

    // MARK: - Agent Configs

    private var agentConfigsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("AGENT CONFIG")
            FlowLayout(spacing: 4) {
                ForEach(Array(project.agentConfigs).sorted(by: { $0.rawValue < $1.rawValue }), id: \.self) { config in
                    AgentConfigBadge(config: config)
                }
            }
        }
    }

    // MARK: - Running Server

    private func serverSection(port: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("DEV SERVER")
            HStack(spacing: 6) {
                Circle()
                    .fill(Color.dySuccess)
                    .frame(width: 6, height: 6)
                Text("Running on port \(port)")
                    .font(.dyFootnote)
                    .foregroundStyle(Color.dySuccess)
            }
        }
    }

    // MARK: - Deployments

    private func deploymentsSection(_ deployments: [Deployment]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("DEPLOYMENTS")
            ForEach(deployments) { deployment in
                HStack {
                    Text(deployment.name)
                        .font(.dyFootnote)
                        .foregroundStyle(Color.dyText)
                    Spacer()
                    Text(deployment.url)
                        .font(.dyCaption)
                        .foregroundStyle(Color.dyAccent)
                        .lineLimit(1)
                }
            }
        }
    }

    // MARK: - Actions

    private var actionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeader("ACTIONS")

            VStack(spacing: 6) {
                // Dev server — prominent, shown first when available
                if let cmd = project.effectiveDevCommand {
                    devServerButton(command: cmd)
                    Divider().background(Color.dyBorder)
                }

                actionButton("Open Claude Code", icon: "cpu", shortcut: "⌘O") {
                    vm.openInClaudeCode(project)
                }

                actionButton("Open Cursor", icon: "cursorarrow.click") {
                    vm.openInCursor(project)
                }

                actionButton("Open in Ghostty", icon: "terminal") {
                    vm.openInGhostty(project: project)
                }

                actionButton("Reveal in Finder", icon: "folder") {
                    vm.openInFinder(project)
                }

                if project.gitInfo?.hasRemote == true {
                    Divider().background(Color.dyBorder)

                    actionButton("Pull Latest", icon: "arrow.down.circle") {
                        Task { await vm.pullLatest(project) }
                    }

                    actionButton("Fetch Remote", icon: "arrow.triangle.2.circlepath") {
                        Task { await vm.fetchRemote(project) }
                    }
                }
            }
        }
    }

    private func devServerButton(command: String) -> some View {
        Button(action: { vm.runDevServer(project) }) {
            HStack {
                Image(systemName: "play.circle.fill")
                    .frame(width: 16)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Run Dev Server")
                    Text(command)
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(Color.dyAccent.opacity(0.7))
                }
                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(DevyardButtonStyle(variant: .primary))
    }

    // MARK: - Helpers

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.dyCaption2)
            .foregroundStyle(Color.dyMuted)
            .tracking(1)
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.dyCaption)
                .foregroundStyle(Color.dyMuted)
                .frame(width: 90, alignment: .leading)
            Text(value)
                .font(.dyCaption)
                .foregroundStyle(Color.dyText)
            Spacer()
        }
    }

    private func actionButton(_ title: String, icon: String, shortcut: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .frame(width: 16)
                Text(title)
                Spacer()
                if let shortcut {
                    Text(shortcut)
                        .foregroundStyle(Color.dyMuted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(DevyardButtonStyle(variant: .secondary))
    }
}

// MARK: - FlowLayout

struct FlowLayout: Layout {
    var spacing: CGFloat = 4

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 300
        var height: CGFloat = 0
        var x: CGFloat = 0
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 {
                height += lineHeight + spacing
                x = 0
                lineHeight = 0
            }
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        height += lineHeight
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                y += lineHeight + spacing
                x = bounds.minX
                lineHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}
