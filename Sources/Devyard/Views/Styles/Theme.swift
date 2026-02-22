import SwiftUI

// MARK: - Color Theme

extension Color {
    static let dyBackground = Color(hex: "#0A0A0A")
    static let dySurface = Color(hex: "#141414")
    static let dyBorder = Color(hex: "#222222")
    static let dyText = Color(hex: "#E0E0E0")
    static let dyMuted = Color(hex: "#606060")
    static let dyAccent = Color(hex: "#F0A500")
    static let dySuccess = Color(hex: "#4CAF50")
    static let dyWarning = Color(hex: "#FF9800")
    static let dyDanger = Color(hex: "#F44336")
    static let dyInfo = Color(hex: "#2196F3")

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Font Theme

extension Font {
    static let dyBody = Font.system(.body, design: .monospaced)
    static let dyCaption = Font.system(.caption, design: .monospaced)
    static let dyCaption2 = Font.system(.caption2, design: .monospaced)
    static let dyTitle = Font.system(.title3, design: .monospaced).weight(.semibold)
    static let dyHeadline = Font.system(.headline, design: .monospaced)
    static let dyFootnote = Font.system(.footnote, design: .monospaced)
}

// MARK: - View Modifiers

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.dySurface)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.dyBorder, lineWidth: 1)
            )
    }
}

struct BadgeStyle: ViewModifier {
    let color: Color

    func body(content: Content) -> some View {
        content
            .font(.dyCaption2)
            .foregroundStyle(color)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(color.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 3))
            .overlay(
                RoundedRectangle(cornerRadius: 3)
                    .stroke(color.opacity(0.3), lineWidth: 1)
            )
    }
}

extension View {
    func cardStyle() -> some View {
        modifier(CardStyle())
    }

    func badgeStyle(color: Color = .dyMuted) -> some View {
        modifier(BadgeStyle(color: color))
    }
}

// MARK: - Language Badge

struct LanguageBadge: View {
    let language: Language

    var color: Color {
        Color(hex: language.color)
    }

    var body: some View {
        Text(language.name)
            .badgeStyle(color: color)
    }
}

// MARK: - Agent Config Badge

struct AgentConfigBadge: View {
    let config: AgentConfig

    var color: Color {
        Color(hex: config.badgeColor)
    }

    var body: some View {
        Text(config.displayName)
            .badgeStyle(color: color)
    }
}

// MARK: - Git Status Badge

struct GitStatusBadge: View {
    let gitInfo: GitInfo

    var body: some View {
        HStack(spacing: 4) {
            if gitInfo.isDirty {
                Circle()
                    .fill(Color.dyWarning)
                    .frame(width: 5, height: 5)
            }
            if gitInfo.aheadCount > 0 {
                Text("\(gitInfo.aheadCount)↑")
                    .foregroundStyle(Color.dyInfo)
            }
            if gitInfo.behindCount > 0 {
                Text("\(gitInfo.behindCount)↓")
                    .foregroundStyle(Color.dyDanger)
            }
            if !gitInfo.isDirty && gitInfo.aheadCount == 0 && gitInfo.behindCount == 0 {
                Text("clean")
                    .foregroundStyle(Color.dySuccess)
            }
        }
        .font(.dyCaption2)
    }
}

// MARK: - Action Button Style

struct DevyardButtonStyle: ButtonStyle {
    var variant: Variant = .primary

    enum Variant {
        case primary, secondary, ghost
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.dyFootnote)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(background(configuration.isPressed))
            .foregroundStyle(foreground)
            .clipShape(RoundedRectangle(cornerRadius: 5))
            .overlay(
                RoundedRectangle(cornerRadius: 5)
                    .stroke(borderColor, lineWidth: 1)
            )
    }

    private func background(_ pressed: Bool) -> Color {
        switch variant {
        case .primary: return pressed ? Color.dyAccent.opacity(0.8) : Color.dyAccent.opacity(0.15)
        case .secondary: return pressed ? Color.dySurface.opacity(0.8) : Color.dySurface
        case .ghost: return pressed ? Color.dyBorder : Color.clear
        }
    }

    private var foreground: Color {
        switch variant {
        case .primary: return .dyAccent
        case .secondary, .ghost: return .dyText
        }
    }

    private var borderColor: Color {
        switch variant {
        case .primary: return .dyAccent.opacity(0.4)
        case .secondary: return .dyBorder
        case .ghost: return .clear
        }
    }
}
