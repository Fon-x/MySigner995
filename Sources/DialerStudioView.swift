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

    @State private var phoneNumber = ""
    @State private var themeName = "MyDialerTheme"
    @State private var exportedURL: URL?
    @State private var statusText = ""
    @State private var isBuilding = false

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
                    VStack(spacing: 16) {
                        // Экран набранного номера
                        HStack {
                            Text(phoneNumber.isEmpty ? "Набери номер" : phoneNumber)
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(phoneNumber.isEmpty ? .white.opacity(0.35) : .white)
                                .lineLimit(1)
                            Spacer()
                            if !phoneNumber.isEmpty {
                                Button {
                                    phoneNumber.removeLast()
                                } label: {
                                    Image(systemName: "delete.left.fill")
                                        .font(.title3)
                                        .foregroundColor(accent)
                                }
                            }
                        }
                        .padding()
                        .liquidGlass(accent: accent, enabled: glass, radius: 16)

                        // Живая клавиатура звонилки
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(keys, id: \.digit) { item in
                                Button {
                                    if phoneNumber.count < 18 {
                                        phoneNumber.append(item.digit)
                                    }
                                } label: {
                                    VStack(spacing: 2) {
                                        Text(item.digit)
                                            .font(.title2)
                                            .fontWeight(.bold)
                                            .foregroundColor(.white)
                                        if showClassicLetters {
                                            Text(item.letters.isEmpty ? " " : item.letters)
                                                .font(.system(size: 9, weight: .semibold))
                                                .foregroundColor(accent)
                                        } else {
                                            Image(systemName: style.filledSymbol)
                                                .font(.system(size: 9))
                                                .foregroundColor(accent)
                                        }
                                    }
                                    .frame(width: 72, height: 72)
                                    .liquidGlass(accent: accent, enabled: glass, radius: shape.cornerRadius)
                                }
                            }
                        }
                        .padding(.horizontal, 24)

                        // Кнопка вызова
                        Button {
                            let clean = phoneNumber.filter { "0123456789+*#".contains($0) }
                            if !clean.isEmpty, let url = URL(string: "tel://\(clean)") {
                                openURL(url)
                            }
                        } label: {
                            Image(systemName: callIcon.symbol)
                                .font(.title2)
                                .foregroundColor(btnText)
                                .frame(width: 74, height: 74)
                                .background(accent)
                                .clipShape(RoundedRectangle(cornerRadius: shape.cornerRadius, style: .continuous))
                                .shadow(color: accent.opacity(0.45), radius: 10)
                        }

                        // Панель кастомизации клавиш звонилки
                        VStack(alignment: .leading, spacing: 12) {
                            Text("НАСТРОЙКА КЛАВИШ ЗВОНКА")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(accent.opacity(0.85))

                            Toggle(isOn: $showClassicLetters) {
                                Text("Классические буквы (ABC) вместо иконок")
                                    .font(.subheadline)
                                    .foregroundColor(.white)
                            }
                            .tint(accent)

                            if !showClassicLetters {
                                Picker("Иконки клавиш", selection: $iconStyleRaw) {
                                    ForEach(PasscodeIconStyle.allCases) { item in
                                        Text(item.rawValue).tag(item.rawValue)
                                    }
                                }
                                .pickerStyle(.segmented)
                            }

                            Picker("Форма кнопок", selection: $buttonShapeRaw) {
                                ForEach(PasscodeButtonShape.allCases) { item in
                                    Text(item.rawValue).tag(item.rawValue)
                                }
                            }
                            .pickerStyle(.segmented)

                            Picker("Кнопка вызова", selection: $callIconRaw) {
                                ForEach(DialerCallIcon.allCases) { item in
                                    Text(item.rawValue).tag(item.rawValue)
                                }
                            }
                            .pickerStyle(.segmented)

                            TextField("Название темы звонилки", text: $themeName)
                                .padding(10)
                                .background(Color.white.opacity(0.08))
                                .cornerRadius(10)
                                .foregroundColor(.white)

                            Button(action: exportDialerTheme) {
                                HStack {
                                    Spacer()
                                    if isBuilding { ProgressView().tint(btnText).padding(.trailing, 6) }
                                    Text(isBuilding ? "РЕНДЕР КЛАВИШ..." : "СКАЧАТЬ ТЕМУ ЗВОНИЛКИ (.DIALTHM)")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(btnText)
                                    Spacer()
                                }
                                .padding(13)
                                .background(accent)
                                .cornerRadius(12)
                            }
                            .disabled(isBuilding)

                            if !statusText.isEmpty {
                                Text(statusText).font(.caption).foregroundColor(accent)
                            }

                            if let exportedURL {
                                ShareLink(item: exportedURL) {
                                    Label("СОХРАНИТЬ В «ФАЙЛЫ» (\(exportedURL.lastPathComponent))", systemImage: "square.and.arrow.up")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(btnText)
                                        .frame(maxWidth: .infinity)
                                        .padding(13)
                                        .background(accent)
                                        .cornerRadius(12)
                                }
                            }
                        }
                        .padding()
                        .liquidGlass(accent: accent, enabled: glass)
                    }
                    .padding()
                }
            }
            .navigationTitle("Звонилка")
