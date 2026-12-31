import SwiftUI

enum AppThemeOption: String, CaseIterable, Identifiable {
    case monoWhite = "Чёрно-белый"
    case cyberYellow = "Чёрно-жёлтый"
    case iceCyan = "Чёрно-голубой"
    case matrixGreen = "Чёрно-зелёный"
    case ultraViolet = "Чёрно-фиолетовый"
    case crimsonRed = "Чёрно-красный"
    case sunsetOrange = "Чёрно-оранжевый"

    var id: String { rawValue }

    var accentColor: Color {
        switch self {
        case .monoWhite: return .white
        case .cyberYellow: return Color(red: 1.0, green: 0.84, blue: 0.0)
        case .iceCyan: return Color(red: 0.0, green: 0.85, blue: 1.0)
        case .matrixGreen: return Color(red: 0.1, green: 0.95, blue: 0.35)
        case .ultraViolet: return Color(red: 0.72, green: 0.35, blue: 1.0)
        case .crimsonRed: return Color(red: 1.0, green: 0.22, blue: 0.28)
        case .sunsetOrange: return Color(red: 1.0, green: 0.52, blue: 0.0)
        }
    }

    var buttonTextColor: Color {
        switch self {
        case .monoWhite, .cyberYellow, .iceCyan, .matrixGreen, .sunsetOrange: return .black
        case .ultraViolet, .crimsonRed: return .white
        }
    }
}

final class ThemeManager: ObservableObject {
    @AppStorage("selected_app_theme") var selectedThemeRaw: String = AppThemeOption.monoWhite.rawValue
    @AppStorage("liquid_glass_enabled") var isLiquidGlassEnabled: Bool = true

    var current: AppThemeOption {
        get { AppThemeOption(rawValue: selectedThemeRaw) ?? .monoWhite }
        set { selectedThemeRaw = newValue.rawValue; objectWillChange.send() }
    }
}

struct LiquidGlassModifier: ViewModifier {
    let accent: Color
    let isEnabled: Bool
    let isHighlighted: Bool
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        if isEnabled {
            content
                .background(.ultraThinMaterial)
                .background(accent.opacity(isHighlighted ? 0.16 : 0.05))
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(isHighlighted ? accent : Color.white.opacity(0.25), lineWidth: isHighlighted ? 1.5 : 1)
                )
        } else {
            content
                .background(Color.white.opacity(isHighlighted ? 0.14 : 0.07))
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(isHighlighted ? accent : Color.clear, lineWidth: 1.5)
                )
        }
    }
}

struct LiquidGlassBackground: View {
    let accent: Color
    let isGlass: Bool

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if isGlass {
                Circle().fill(accent.opacity(0.2)).frame(width: 260, height: 260).blur(radius: 75).offset(x: -100, y: -220)
                Circle().fill(accent.opacity(0.15)).frame(width: 220, height: 220).blur(radius: 75).offset(x: 120, y: 200)
            }
        }
        .ignoresSafeArea()
    }
}

extension View {
    func liquidGlass(accent: Color, enabled: Bool, highlighted: Bool = false, radius: CGFloat = 16) -> some View {
        modifier(LiquidGlassModifier(accent: accent, isEnabled: enabled, isHighlighted: highlighted, cornerRadius: radius))
    }
}
