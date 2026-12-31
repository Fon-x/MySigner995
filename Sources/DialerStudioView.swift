import SwiftUI
import ZIPFoundation

enum DialerCallIcon: String, CaseIterable, Identifiable {
    case phone = "Трубка"
    case bolt = "Молния"
    case flame = "Огонь"
    case crown = "Корона"

    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .phone: return "phone.fill"
        case .bolt: return "bolt.fill"
        case .flame: return "flame.fill"
        case .crown: return "crown.fill"
        }
    }
}

struct DialerStudioView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.openURL) private var openURL
    @AppStorage("dialer_icon_style") private var iconStyleRaw = PasscodeIconStyle.bolt.rawValue
    @AppStorage("dialer_button_shape") private var buttonShapeRaw = PasscodeButtonShape.circle.rawValue
    @AppStorage("dialer_call_icon") private var callIconRaw = DialerCallIcon.phone.rawValue
    @AppStorage("dialer_show_letters") private var showClassicLetters = false
    @AppStorage("dialer_mono_font") private var useMonoFont = false
    @AppStorage("dialer_glow") private var glowLevel: Double = 0.5
    @State private var phoneNumber = ""
    @State private var themeName = "MyDialerTheme"
    @State private var exportedURL: URL?
    @State private var statusText = ""

    private let keys: [(digit: String, letters: String)] = [
        ("1", ""), ("2", "ABC"), ("3", "DEF"),
        ("4", "GHI"), ("5", "JKL"), ("6", "MNO"),
        ("7", "PQRS"), ("8", "TUV"), ("9", "WXYZ"),
        ("*", ""), ("0", "+"), ("#", "")
    ]
    private let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        let accent = themeManager.current.accentColor
        let btnText = themeManager.current.buttonTextColor
        let glass = themeManager.isLiquidGlassEnabled
        let style = PasscodeIconStyle(rawValue: iconStyleRaw) ?? .bolt
        let shape = PasscodeButtonShape(rawValue: buttonShapeRaw) ?? .circle
        let callIcon = DialerCallIcon(rawValue: callIconRaw) ?? .phone

        NavigationStack {
            ZStack {
                LiquidGlassBackground(accent: accent, isGlass: glass)
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        // Маркет пресетов звонилки
                        Text("МАРКЕТ ЗАГОТОВОК ЗВОНИЛКИ")
                            .font(.caption).fontWeight(.bold).foregroundColor(accent.opacity(0.85))
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                dialPresetChip("Тактический Квадрат", icon: "shield.fill", accent: accent, glass: glass) {
                                    iconStyleRaw = PasscodeIconStyle.shield.rawValue
                                    buttonShapeRaw = PasscodeButtonShape.roundedSquare.rawValue
                                    callIconRaw = DialerCallIcon.bolt.rawValue
                                    showClassicLetters = false
                                    useMonoFont = true
                                    glowLevel = 0.85
                                    themeName = "TacticalDialer"
                                }
                                dialPresetChip("Огненный Вызов", icon: "flame.fill", accent: accent, glass: glass) {
                                    iconStyleRaw = PasscodeIconStyle.flame.rawValue
                                    buttonShapeRaw = PasscodeButtonShape.capsule.rawValue
                                    callIconRaw = DialerCallIcon.flame.rawValue
                                    showClassicLetters = false
                                    useMonoFont = false
                                    glowLevel = 1.0
                                    themeName = "FlameDialer"
                                }
                                dialPresetChip("Королевский VIP", icon: "crown.fill", accent: accent, glass: glass) {
                                    iconStyleRaw = PasscodeIconStyle.crown.rawValue
                                    buttonShapeRaw = PasscodeButtonShape.circle.rawValue
                                    callIconRaw = DialerCallIcon.crown.rawValue
                                    showClassicLetters = false
                                    useMonoFont = false
                                    glowLevel = 0.7
                                    themeName = "RoyalDialer"
                                }
                                dialPresetChip("Классика iOS", icon: "phone.fill", accent: accent, glass: glass) {
                                    buttonShapeRaw = PasscodeButtonShape.circle.rawValue
                                    callIconRaw = DialerCallIcon.phone.rawValue
                                    showClassicLetters = true
                                    useMonoFont = false
                                    glowLevel = 0.2
                                    themeName = "ClassicGlassDialer"
                                }
                            }
                        }

                        HStack {
                            Text(phoneNumber.isEmpty ? "Набери номер" : phoneNumber)
                                .font(.system(size: 24, weight: .bold, design: useMonoFont ? .monospaced : .rounded))
                                .foregroundColor(phoneNumber.isEmpty ? .white.opacity(0.35) : .white)
                                .lineLimit(1)
                            Spacer()
                            if !phoneNumber.isEmpty {
                                Button { phoneNumber.removeLast() } label: {
                                    Image(systemName: "delete.left.fill").font(.title3).foregroundColor(accent)
                                }
                            }
                        }
                        .padding().liquidGlass(accent: accent, enabled: glass, radius: 16)

                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(keys, id: \.digit) { item in
                                Button {
                                    if phoneNumber.count < 18 { phoneNumber.append(item.digit) }
                                } label: {
                                    VStack(spacing: 2) {
                                        Text(item.digit)
                                            .font(.system(size: 24, weight: .bold, design: useMonoFont ? .monospaced : .rounded))
                                            .foregroundColor(.white)
                                        if showClassicLetters {
                                            Text(item.letters.isEmpty ? " " : item.letters).font(.system(size: 9, weight: .semibold)).foregroundColor(accent)
                                        } else {
                                            Image(systemName: style.filledSymbol).font(.system(size: 9)).foregroundColor(accent)
                                        }
                                    }
                                    .frame(width: 72, height: 72)
                                    .liquidGlass(accent: accent, enabled: glass, radius: shape.cornerRadius)
                                    .shadow(color: accent.opacity(glowLevel * 0.4), radius: 8)
                                }
                            }
                        }
                        .padding(.horizontal, 24)

                        HStack {
                            Spacer()
                            Button {
                                let clean = phoneNumber.filter { "0123456789+*#".contains($0) }
                                if !clean.isEmpty, let url = URL(string: "tel://\(clean)") { openURL(url) }
                            } label: {
                                Image(systemName: callIcon.symbol)
                                    .font(.title2).foregroundColor(btnText)
                                    .frame(width: 72, height: 72).background(accent)
                                    .clipShape(RoundedRectangle(cornerRadius: shape.cornerRadius, style: .continuous))
                                    .shadow(color: accent.opacity(glowLevel * 0.7), radius: 12)
                            }
                            Spacer()
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            Toggle("Буквы (ABC) вместо иконок", isOn: $showClassicLetters).tint(accent).foregroundColor(.white)
                            Toggle("Хакерский шрифт цифр (Mono)", isOn: $useMonoFont).tint(accent).foregroundColor(.white)

                            if !showClassicLetters {
                                HStack {
                                    Text("Иконка клавиш").foregroundColor(.white)
                                    Spacer()
                                    Picker("Иконки", selection: $iconStyleRaw) {
                                        ForEach(PasscodeIconStyle.allCases) { item in Text(item.rawValue).tag(item.rawValue) }
                                    }
                                    .tint(accent)
                                }
                            }

                            Picker("Форма", selection: $buttonShapeRaw) {
                                ForEach(PasscodeButtonShape.allCases) { item in Text(item.rawValue).tag(item.rawValue) }
                            }
                            .pickerStyle(.segmented)

                            Picker("Вызов", selection: $callIconRaw) {
                                ForEach(DialerCallIcon.allCases) { item in Text(item.rawValue).tag(item.rawValue) }
                            }
