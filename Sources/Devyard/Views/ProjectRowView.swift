import SwiftUI

struct ProjectRowView: View {
    let project: Project
    let isSelected: Bool
    var onSelect: () -> Void
    var onToggleFavorite: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(alignment: .top, spacing: 8) {
                // Favorite star
                Button(action: onToggleFavorite) {
                    Image(systemName: project.isFavorite ? "star.fill" : "star")
                        .font(.system(size: 10))
                        .foregroundStyle(project.isFavorite ? Color.dyAccent : Color.dyMuted)
                        .frame(width: 14, height: 14)
                }
                .buttonStyle(.plain)
                .padding(.top, 1)

                VStack(alignment: .leading, spacing: 3) {
                    // Name + time
                    HStack {
                        Text(project.displayName)
                            .font(.dyBody)
                            .foregroundStyle(Color.dyText)
                            .lineLimit(1)

                        Spacer()

                        if let date = project.gitInfo?.lastCommitDate {
                            Text(date.relativeDescription)
                                .font(.dyCaption2)
                                .foregroundStyle(Color.dyMuted)
                        }
                    }

                    // Language badges + agent configs
                    HStack(spacing: 4) {
                        ForEach(project.languages.prefix(3)) { lang in
                            LanguageBadge(language: lang)
                        }
                        ForEach(Array(project.agentConfigs).sorted(by: { $0.rawValue < $1.rawValue }), id: \.self) { config in
                            AgentConfigBadge(config: config)
                        }
                        if let port = project.runningPort {
                            Text(":\(port)")
                                .badgeStyle(color: .dySuccess)
                        }
                        Spacer()
                    }

                    // Git status
                    if let git = project.gitInfo {
                        HStack(spacing: 4) {
                            Text(git.branch)
                                .font(.dyCaption)
                                .foregroundStyle(Color.dyMuted)
                            Text("·")
                                .font(.dyCaption)
                                .foregroundStyle(Color.dyMuted)
                            GitStatusBadge(gitInfo: git)
                        }
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(isSelected ? Color.dyAccent.opacity(0.1) : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(
            Rectangle()
                .fill(isSelected ? Color.dyAccent : Color.clear)
                .frame(width: 2)
                .frame(maxHeight: .infinity),
            alignment: .leading
        )
    }
}
