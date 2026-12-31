import SwiftUI

enum PasscodeIconStyle: String, CaseIterable, Identifiable, Codable {
    case bolt = "Молния"
    case flame = "Огонь"
    case crown = "Корона"
    case heart = "Сердце"
    case star = "Звезда"
    case shield = "Щит"
    case diamond = "Алмаз"
    case eye = "Глаз"

    var id: String { rawValue }
    var filledSymbol: String {
        switch self {
        case .bolt: return "bolt.fill"
        case .flame: return "flame.fill"
        case .crown: return "crown.fill"
        case .heart: return "heart.fill"
        case .star: return "star.fill"
        case .shield: return "shield.fill"
        case .diamond: return "diamond.fill"
        case .eye: return "eye.fill"
        }
    }
    var emptySymbol: String {
        switch self {
        case .bolt: return "bolt"
        case .flame: return "flame"
        case .crown: return "crown"
        case .heart: return "heart"
        case .star: return "star"
        case .shield: return "shield"
        case .diamond: return "diamond"
        case .eye: return "eye"
        }
    }
}

enum PasscodeButtonShape: String, CaseIterable, Identifiable, Codable {
    case circle = "Круг"
    case roundedSquare = "Квадрат"
    case capsule = "Капсула"

    var id: String { rawValue }
    var cornerRadius: CGFloat {
        switch self {
        case .circle: return 38
        case .roundedSquare: return 16
        case .capsule: return 28
        }
    }
}

struct LockScreenView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @AppStorage("app_passcode_value") private var savedPasscode = "1234"
    @AppStorage("app_passcode_icon") private var iconStyleRaw = PasscodeIconStyle.bolt.rawValue
    @AppStorage("app_passcode_shape") private var buttonShapeRaw = PasscodeButtonShape.circle.rawValue
    @AppStorage("app_passcode_title") private var customTitle = "ВВЕДИ КОД-ПАРОЛЬ"
    @AppStorage("app_passcode_glow") private var glowIntensity: Double = 0.5

    @Binding var isUnlocked: Bool
    @State private var enteredCode = ""
    @State private var isWrong = false

    private let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        let accent = themeManager.current.accentColor
        let glass = themeManager.isLiquidGlassEnabled
        let style = PasscodeIconStyle(rawValue: iconStyleRaw) ?? .bolt
        let shape = PasscodeButtonShape(rawValue: buttonShapeRaw) ?? .circle

        ZStack {
            LiquidGlassBackground(accent: accent, isGlass: glass)
            VStack(spacing: 24) {
                Spacer()
                Image(systemName: style.filledSymbol)
                    .font(.system(size: 46))
                    .foregroundColor(accent)
                    .shadow(color: accent.opacity(glowIntensity), radius: 14)

                Text(isWrong ? "НЕВЕРНЫЙ КОД" : customTitle)
                    .font(.headline).fontWeight(.bold)
                    .foregroundColor(isWrong ? .red : .white)

                HStack(spacing: 18) {
                    ForEach(0..<4, id: \.self) { idx in
                        Image(systemName: idx < enteredCode.count ? style.filledSymbol : style.emptySymbol)
                            .font(.title2)
                            .foregroundColor(idx < enteredCode.count ? accent : .white.opacity(0.35))
                            .scaleEffect(idx < enteredCode.count ? 1.15 : 1.0)
                    }
                }

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(1...9, id: \.self) { num in
                        digitButton("\(num)", accent: accent, glass: glass, icon: style.emptySymbol, radius: shape.cornerRadius)
                    }
                    Color.clear.frame(height: 68)
                    digitButton("0", accent: accent, glass: glass, icon: style.emptySymbol, radius: shape.cornerRadius)
                    Button {
                        if !enteredCode.isEmpty { enteredCode.removeLast() }
                    } label: {
                        Image(systemName: "delete.left.fill")
                            .font(.title2).foregroundColor(.white)
                            .frame(width: 74, height: 74)
                            .liquidGlass(accent: accent, enabled: glass, radius: shape.cornerRadius)
                    }
                }
                .padding(.horizontal, 36)
                Spacer()
            }
        }
    }

    private func digitButton(_ digit: String, accent: Color, glass: Bool, icon: String, radius: CGFloat) -> some View {
        Button {
            guard enteredCode.count < 4 else { return }
            enteredCode.append(digit)
            if enteredCode.count == 4 {
                if enteredCode == savedPasscode {
                    withAnimation { isUnlocked = true }
                } else {
                    isWrong = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                        enteredCode = ""
                        isWrong = false
                    }
                }
            }
        } label: {
            VStack(spacing: 2) {
                Text(digit).font(.title2).fontWeight(.bold).foregroundColor(.white)
                Image(systemName: icon).font(.system(size: 9)).foregroundColor(accent.opacity(0.8))
            }
            .frame(width: 74, height: 74)
            .liquidGlass(accent: accent, enabled: glass, radius: radius)
            .shadow(color: accent.opacity(glowIntensity * 0.4), radius: 8)
        }
    }
}
