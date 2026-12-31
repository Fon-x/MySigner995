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
                    VStack(spacing: 14) {
                        HStack {
                            Text(phoneNumber.isEmpty ? "Набери номер" : phoneNumber)
                                .font(.title2).fontWeight(.bold)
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
                                        Text(item.digit).font(.title2).fontWeight(.bold).foregroundColor(.white)
                                        if showClassicLetters {
                                            Text(item.letters.isEmpty ? " " : item.letters).font(.system(size: 9, weight: .semibold)).foregroundColor(accent)
                                        } else {
                                            Image(systemName: style.filledSymbol).font(.system(size: 9)).foregroundColor(accent)
                                        }
                                    }
                                    .frame(width: 72, height: 72)
                                    .liquidGlass(accent: accent, enabled: glass, radius: shape.cornerRadius)
                                }
                            }
                        }
                        .padding(.horizontal, 24)

                        Button {
                            let clean = phoneNumber.filter { "0123456789+*#".contains($0) }
                            if !clean.isEmpty, let url = URL(string: "tel://\(clean)") { openURL(url) }
                        } label: {
                            Image(systemName: callIcon.symbol)
                                .font(.title2).foregroundColor(btnText)
                                .frame(width: 72, height: 72).background(accent)
                                .clipShape(RoundedRectangle(cornerRadius: shape.cornerRadius, style: .continuous))
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            Toggle("Буквы (ABC) вместо иконок", isOn: $showClassicLetters).tint(accent).foregroundColor(.white)
                            if !showClassicLetters {
                                Picker("Иконки", selection: $iconStyleRaw) {
                                    ForEach(PasscodeIconStyle.allCases) { item in Text(item.rawValue).tag(item.rawValue) }
                                }
                                .pickerStyle(.segmented)
                            }
                            Picker("Форма", selection: $buttonShapeRaw) {
                                ForEach(PasscodeButtonShape.allCases) { item in Text(item.rawValue).tag(item.rawValue) }
                            }
                            .pickerStyle(.segmented)
                            Picker("Вызов", selection: $callIconRaw) {
                                ForEach(DialerCallIcon.allCases) { item in Text(item.rawValue).tag(item.rawValue) }
                            }
                            .pickerStyle(.segmented)

                            TextField("Название темы (.dialthm)", text: $themeName)
                                .padding(10).background(Color.white.opacity(0.08)).cornerRadius(10).foregroundColor(.white)

                            Button("СКАЧАТЬ ТЕМУ ЗВОНИЛКИ (.DIALTHM)", action: exportDialerTheme)
                                .font(.caption).fontWeight(.bold).foregroundColor(btnText)
                                .frame(maxWidth: .infinity).padding(13).background(accent).cornerRadius(12)

                            if !statusText.isEmpty { Text(statusText).font(.caption).foregroundColor(accent) }
                            if let exportedURL {
                                ShareLink(item: exportedURL) {
                                    Label("СОХРАНИТЬ В «ФАЙЛЫ»", systemImage: "square.and.arrow.up")
                                        .font(.caption).fontWeight(.bold).foregroundColor(btnText)
                                        .frame(maxWidth: .infinity).padding(13).background(accent).cornerRadius(12)
                                }
                            }
                        }
                        .padding().liquidGlass(accent: accent, enabled: glass)
                    }
                    .padding()
                }
            }
            .navigationTitle("Звонилка")
            .preferredColorScheme(.dark)
        }
    }

    @MainActor
    private func exportDialerTheme() {
        let accent = themeManager.current.accentColor
        let glass = themeManager.isLiquidGlassEnabled
        let style = PasscodeIconStyle(rawValue: iconStyleRaw) ?? .bolt
        let shape = PasscodeButtonShape(rawValue: buttonShapeRaw) ?? .circle
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathComponent("DialerTheme")
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)

        for item in keys {
            let keyView = VStack(spacing: 4) {
                Text(item.digit).font(.system(size: 56, weight: .bold, design: .rounded)).foregroundColor(.white)
                Image(systemName: style.filledSymbol).font(.system(size: 22)).foregroundColor(accent)
            }
            .frame(width: 220, height: 220)
            .background(RoundedRectangle(cornerRadius: shape.cornerRadius * 2.8, style: .continuous).fill(glass ? accent.opacity(0.22) : Color.white.opacity(0.12)))
            .overlay(RoundedRectangle(cornerRadius: shape.cornerRadius * 2.8, style: .continuous).stroke(accent, lineWidth: 4))

            let renderer = ImageRenderer(content: keyView)
            renderer.scale = 1.0
            let safeName = item.digit == "*" ? "star" : (item.digit == "#" ? "hash" : item.digit)
            if let img = renderer.uiImage, let data = img.pngData() {
                try? data.write(to: dir.appendingPathComponent("dialer_\(safeName).png"))
            }
        }

        let cleanName = themeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "MyDialerTheme" : themeName.trimmingCharacters(in: .whitespacesAndNewlines)
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fileName = cleanName.replacingOccurrences(of: " ", with: "_")
        let out = docs.appendingPathComponent("\(fileName).dialthm")
        try? fm.removeItem(at: out)
        try? fm.zipItem(at: dir, to: out, shouldKeepParent: false)
        exportedURL = out
        statusText = "Файл \(fileName).dialthm готов! Нажми кнопку ниже для сохранения в «Файлы»."
    }
}
