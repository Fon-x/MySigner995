import SwiftUI
import ZIPFoundation

struct PasscodeStudioView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @AppStorage("app_passcode_enabled") private var isPasscodeEnabled = false
    @AppStorage("app_passcode_value") private var savedPasscode = "1234"
    @AppStorage("app_passcode_icon") private var iconStyleRaw = PasscodeIconStyle.bolt.rawValue
    @AppStorage("app_passcode_shape") private var buttonShapeRaw = PasscodeButtonShape.circle.rawValue
    @AppStorage("app_passcode_title") private var customTitle = "ВВЕДИ КОД-ПАРОЛЬ"
    @AppStorage("app_passcode_glow") private var glowIntensity: Double = 0.5
    @State private var themeName = "MyCustomTheme"
    @State private var exportedFileURL: URL?
    @State private var exportStatus = ""

    var body: some View {
        let accent = themeManager.current.accentColor
        let btnText = themeManager.current.buttonTextColor
        let glass = themeManager.isLiquidGlassEnabled
        let style = PasscodeIconStyle(rawValue: iconStyleRaw) ?? .bolt
        let shape = PasscodeButtonShape(rawValue: buttonShapeRaw) ?? .circle

        NavigationStack {
            ZStack {
                LiquidGlassBackground(accent: accent, isGlass: glass)
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                presetChip("Кибер-Молния", "bolt.fill", accent, glass) { iconStyleRaw = PasscodeIconStyle.bolt.rawValue; buttonShapeRaw = PasscodeButtonShape.roundedSquare.rawValue; customTitle = "ACCESS DENIED"; glowIntensity = 0.9; themeName = "CyberBolt" }
                                presetChip("Корона VIP", "crown.fill", accent, glass) { iconStyleRaw = PasscodeIconStyle.crown.rawValue; buttonShapeRaw = PasscodeButtonShape.circle.rawValue; customTitle = "VIP ДОСТУП"; glowIntensity = 0.7; themeName = "RoyalCrown" }
                                presetChip("Огонь", "flame.fill", accent, glass) { iconStyleRaw = PasscodeIconStyle.flame.rawValue; buttonShapeRaw = PasscodeButtonShape.capsule.rawValue; customTitle = "FIRE LOCK"; glowIntensity = 1.0; themeName = "HellFire" }
                                presetChip("Щит", "shield.fill", accent, glass) { iconStyleRaw = PasscodeIconStyle.shield.rawValue; buttonShapeRaw = PasscodeButtonShape.roundedSquare.rawValue; customTitle = "ЗАЩИЩЕНО"; glowIntensity = 0.4; themeName = "ShieldPass" }
                            }
                        }

                        Toggle("Защита входа код-паролем", isOn: $isPasscodeEnabled).tint(accent).fontWeight(.semibold).foregroundColor(.white)
                            .padding().liquidGlass(accent: accent, enabled: glass, highlighted: isPasscodeEnabled)

                        VStack(spacing: 12) {
                            HStack(spacing: 16) {
                                ForEach(["1", "2", "3"], id: \.self) { num in
                                    VStack(spacing: 2) {
                                        Text(num).font(.title3).fontWeight(.bold).foregroundColor(.white)
                                        Image(systemName: style.filledSymbol).font(.system(size: 10)).foregroundColor(accent)
                                    }
                                    .frame(width: 64, height: 64).liquidGlass(accent: accent, enabled: glass, highlighted: true, radius: shape.cornerRadius * 0.85)
                                    .shadow(color: accent.opacity(glowIntensity * 0.6), radius: 8)
                                }
                            }
                            HStack {
                                Text("Код (4 цифры):").foregroundColor(.white.opacity(0.85))
                                Spacer()
                                TextField("1234", text: $savedPasscode).keyboardType(.numberPad).multilineTextAlignment(.trailing)
                                    .frame(width: 80).padding(8).background(Color.white.opacity(0.1)).cornerRadius(8).foregroundColor(accent)
                                    .onChange(of: savedPasscode) { val in if val.count > 4 { savedPasscode = String(val.prefix(4)) } }
                            }
                            TextField("Заголовок экрана", text: $customTitle).padding(10).background(Color.white.opacity(0.08)).cornerRadius(10).foregroundColor(.white)
                            HStack {
                                Text("Иконка кнопок").foregroundColor(.white); Spacer()
                                Picker("Иконка", selection: $iconStyleRaw) { ForEach(PasscodeIconStyle.allCases) { item in Text(item.rawValue).tag(item.rawValue) } }.tint(accent)
                            }
                            Picker("Форма", selection: $buttonShapeRaw) { ForEach(PasscodeButtonShape.allCases) { item in Text(item.rawValue).tag(item.rawValue) } }.pickerStyle(.segmented)
                            HStack { Text("Свечение").font(.caption).foregroundColor(.white); Slider(value: $glowIntensity, in: 0...1).tint(accent) }
                            TextField("Название файла (.passthm)", text: $themeName).padding(10).background(Color.white.opacity(0.08)).cornerRadius(10).foregroundColor(.white)
                        }
                        .padding().liquidGlass(accent: accent, enabled: glass)

                        Button("СОБРАТЬ И СКАЧАТЬ .PASSTHM", action: buildPassthmFile)
                            .fontWeight(.bold).foregroundColor(btnText).frame(maxWidth: .infinity).padding(14).background(accent).cornerRadius(14)

                        if !exportStatus.isEmpty { Text(exportStatus).font(.caption).foregroundColor(accent) }
                        if let fileURL = exportedFileURL {
                            ShareLink(item: fileURL) {
                                Label("СОХРАНИТЬ В «ФАЙЛЫ» (\(fileURL.lastPathComponent))", systemImage: "square.and.arrow.up")
                                    .font(.caption).fontWeight(.bold).foregroundColor(btnText).frame(maxWidth: .infinity).padding(14).background(accent).cornerRadius(14)
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Пароль").preferredColorScheme(.dark)
        }
    }

    private func presetChip(_ title: String, _ icon: String, _ accent: Color, _ glass: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) { Image(systemName: icon).foregroundColor(accent); Text(title).font(.caption).fontWeight(.bold).foregroundColor(.white) }
                .padding(.horizontal, 12).padding(.vertical, 8).liquidGlass(accent: accent, enabled: glass, radius: 12)
        }
    }

    @MainActor
    private func buildPassthmFile() {
        let accent = themeManager.current.accentColor
        let glass = themeManager.isLiquidGlassEnabled
        let style = PasscodeIconStyle(rawValue: iconStyleRaw) ?? .bolt
        let shape = PasscodeButtonShape(rawValue: buttonShapeRaw) ?? .circle
        let fm = FileManager.default
        let bundleDir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathComponent("PasscodeTheme")
        try? fm.createDirectory(at: bundleDir, withIntermediateDirectories: true)

        for digit in 0...9 {
            let buttonView = VStack(spacing: 4) {
                Text("\(digit)").font(.system(size: 56, weight: .bold, design: .rounded)).foregroundColor(.white)
                Image(systemName: style.filledSymbol).font(.system(size: 22)).foregroundColor(accent)
            }
            .frame(width: 225, height: 225)
            .background(RoundedRectangle(cornerRadius: shape.cornerRadius * 2.8, style: .continuous).fill(glass ? accent.opacity(0.22) : Color.white.opacity(0.12)))
            .overlay(RoundedRectangle(cornerRadius: shape.cornerRadius * 2.8, style: .continuous).stroke(accent, lineWidth: 4))

            let renderer = ImageRenderer(content: buttonView); renderer.scale = 1.0
            if let uiImage = renderer.uiImage, let pngData = uiImage.pngData() {
                try? pngData.write(to: bundleDir.appendingPathComponent("\(digit).png"))
            }
        }

        let cleanName = themeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "MyCustomTheme" : themeName.trimmingCharacters(in: .whitespacesAndNewlines)
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let safeFileName = cleanName.replacingOccurrences(of: " ", with: "_")
        let outURL = docs.appendingPathComponent("\(safeFileName).passthm")
        try? fm.removeItem(at: outURL)
        try? fm.zipItem(at: bundleDir, to: outURL, shouldKeepParent: false)
        exportedFileURL = outURL
        exportStatus = "Файл \(safeFileName).passthm готов! Нажми кнопку ниже."
    }
}
