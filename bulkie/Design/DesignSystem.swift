import SwiftUI

// MARK: - Typography (Satoshi)

enum BulkieFonts {
    static let regular = "Satoshi-Regular"
    static let light = "Satoshi-Light"
    static let rubik = "Rubik"

    static func heading(_ size: CGFloat) -> Font {
        .custom(regular, size: size).bold()
    }

    static func body(_ size: CGFloat = 17) -> Font {
        .custom(regular, size: size)
    }

    static func secondary(_ size: CGFloat = 15) -> Font {
        .custom(light, size: size)
    }

    static func mono(_ size: CGFloat = 15) -> Font {
        .custom(regular, size: size).monospacedDigit()
    }

    /// Rubik variable font -- use .weight() to select weight
    static func rubik(_ size: CGFloat) -> Font {
        .custom(rubik, size: size)
    }

    static let navLarge: UIFont = UIFont(name: regular, size: 34) ?? .systemFont(ofSize: 34, weight: .bold)
    static let navInline: UIFont = UIFont(name: regular, size: 17) ?? .systemFont(ofSize: 17, weight: .semibold)
}

// MARK: - Color Palette

enum BulkieColors {
    static let background = Color(red: 229/255, green: 227/255, blue: 223/255)
    static let surface = Color(red: 216/255, green: 214/255, blue: 210/255)
    static let baseDark = Color(red: 42/255, green: 24/255, blue: 9/255)
    static let primaryAccent = baseDark
    static let secondaryAccent = Color(hex: 0x22C7A8)

    static let textPrimary = baseDark
    static let textSecondary = baseDark.opacity(0.5)

    static let safe = Color(hex: 0x4CAF50)
    static let rising = Color(hex: 0xFFC107)
    static let critical = Color(hex: 0xF44336)

    static func riskColor(for level: RiskLevel) -> Color {
        switch level {
        case .safe: safe
        case .rising: rising
        case .critical: critical
        }
    }

    // Slogan color
    static let sloganPink = Color(red: 1, green: 0.2, blue: 0.6)

    // Chart line color (matches cash out button background)
    static let chartLine = cashOutBg

    // Live game button colors
    static let cashOutBg = Color(red: 0, green: 0.22, blue: 0.15)
    static let cashOutStroke = Color(red: 0.22, green: 0.71, blue: 0.56)
    static let addBg = Color(red: 1, green: 0.28, blue: 0.03)
    static let addStroke = Color(red: 1, green: 0.85, blue: 0.64)
    static let buttonLabel = Color(red: 0.9, green: 0.89, blue: 0.87)
}

extension Color {
    init(hex: UInt, opacity: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

// MARK: - Glass Morphism

struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.15), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 16) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius))
    }
}

// MARK: - Button Styles

private let buttonShadow: Color = .black.opacity(0.08)
private let buttonShadowRadius: CGFloat = 8
private let buttonShadowY: CGFloat = 3

struct PrimaryButtonStyle: ButtonStyle {
    var isFullWidth = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(BulkieFonts.heading(17))
            .foregroundStyle(.white)
            .frame(maxWidth: isFullWidth ? .infinity : nil)
            .padding(.vertical, 16)
            .padding(.horizontal, 32)
            .background(BulkieColors.primaryAccent)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [.white.opacity(0.35), .white.opacity(0.08), .clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: buttonShadow, radius: buttonShadowRadius, y: buttonShadowY)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
            .sensoryFeedback(.impact(flexibility: .solid, intensity: 0.5), trigger: configuration.isPressed)
    }
}

struct GreenButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(BulkieFonts.heading(17))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .padding(.horizontal, 32)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(BulkieColors.safe.opacity(0.88))
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                .white.opacity(0.6),
                                .white.opacity(0.15),
                                BulkieColors.safe.opacity(0.3),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.5
                    )
            )
            .shadow(color: BulkieColors.safe.opacity(0.35), radius: 14, y: 5)
            .shadow(color: buttonShadow, radius: buttonShadowRadius, y: buttonShadowY)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
            .sensoryFeedback(.impact(flexibility: .solid, intensity: 0.5), trigger: configuration.isPressed)
    }
}

/// Reusable cash-out-style button (dark green bg, teal stroke, Rubik heavy)
struct CashOutButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(BulkieFonts.rubik(24).weight(.heavy))
            .foregroundStyle(BulkieColors.buttonLabel)
            .padding(.horizontal, 32)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(BulkieColors.cashOutBg)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .inset(by: 0.5)
                    .stroke(BulkieColors.cashOutStroke, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
            .sensoryFeedback(.impact(flexibility: .solid, intensity: 0.5), trigger: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(BulkieFonts.body(15))
            .foregroundStyle(BulkieColors.primaryAccent)
            .padding(.vertical, 12)
            .padding(.horizontal, 24)
            .background(BulkieColors.surface)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .shadow(color: buttonShadow, radius: buttonShadowRadius, y: buttonShadowY)
            .opacity(configuration.isPressed ? 0.7 : 1)
            .sensoryFeedback(.impact(flexibility: .solid, intensity: 0.4), trigger: configuration.isPressed)
    }
}

struct PillButtonStyle: ButtonStyle {
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(BulkieFonts.body(15))
            .foregroundStyle(isSelected ? .white : BulkieColors.textPrimary)
            .padding(.vertical, 10)
            .padding(.horizontal, 20)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(isSelected ? BulkieColors.primaryAccent : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(
                        isSelected ? Color.clear : BulkieColors.textSecondary.opacity(0.3),
                        lineWidth: 1.5
                    )
            )
            .shadow(color: isSelected ? buttonShadow : .clear, radius: buttonShadowRadius, y: buttonShadowY)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
            .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.4), trigger: configuration.isPressed)
    }
}

// MARK: - Card Component

struct GameCardView<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(BulkieColors.surface)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Section Header

struct SectionHeader: View {
    let title: String
    let subtitle: String?

    init(_ title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(BulkieFonts.heading(17))
                .foregroundStyle(BulkieColors.textPrimary)
            if let subtitle {
                Text(subtitle)
                    .font(BulkieFonts.secondary(15))
                    .foregroundStyle(BulkieColors.textSecondary)
            }
        }
    }
}

// MARK: - Status Dot

struct ConnectionDot: View {
    let status: ConnectionStatus

    enum ConnectionStatus {
        case connected, degraded, disconnected

        var color: Color {
            switch self {
            case .connected: BulkieColors.safe
            case .degraded: BulkieColors.rising
            case .disconnected: BulkieColors.critical
            }
        }
    }

    var body: some View {
        Circle()
            .fill(status.color)
            .frame(width: 8, height: 8)
    }
}
