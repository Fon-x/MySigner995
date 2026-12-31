import SwiftUI
import ZIPFoundation

struct SettingsView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @AppStorage("app_passcode_enabled") private var isPasscodeEnabled = false
    @AppStorage("app_passcode_value") private var savedPasscode = "1234"
    @AppStorage("app_passcode_icon") private var iconStyleRaw = PasscodeIconStyle.bolt.rawValue
    @AppStorage("app_passcode_shape") private var buttonShapeRaw = PasscodeButtonShape.circle.rawValue
    @AppStorage("app_passcode_title") private var customTitle = "ВВЕДИ КОД-ПАРОЛЬ"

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
                    VStack(alignment: .leading, spacing: 16) {
                        Text("КОНСТРУКТОР КОД-ПАРОЛЯ")
                            .font(.caption).fontWeight(.bold).foregroundColor(accent.opacity(0.8))

                        VStack(spacing: 14) {
                            Toggle(isOn: $isPasscodeEnabled) {
                                Text("Вход по код-паролю").fontWeight(.semibold).foregroundColor(.white)
                            }
                            .tint(accent)

                            HStack(spacing: 14) {
                                ForEach(["1", "2", "3"], id: \.self) { num in
                                    VStack(spacing: 2) {
                                        Text(num).font(.headline).fontWeight(.bold).foregroundColor(.white)
                                        Image(systemName: style.filledSymbol).font(.system(size: 9)).foregroundColor(accent)
                                    }
                                    .frame(width: 54, height: 54)
                                    .liquidGlass(accent: accent, enabled: glass, highlighted: true, radius: shape.cornerRadius * 0.75)
                                }
                            }

                            HStack {
                                Text("Код (4 цифры):").foregroundColor(.white.opacity(0.8))
                                Spacer()
                                TextField("1234", text: $savedPasscode)
                                    .keyboardType(.numberPad)
                                    .multilineTextAlignment(.trailing)
                                    .frame(width: 80).padding(8)
                                    .background(Color.white.opacity(0.1)).cornerRadius(8)
                                    .foregroundColor(accent)
                                    .onChange(of: savedPasscode) { val in
                                        if val.count > 4 { savedPasscode = String(val.prefix(4)) }
                                    }
                            }

                            TextField("Заголовок экрана входа", text: $customTitle)
                                .padding(10).background(Color.white.opacity(0.08)).cornerRadius(10).foregroundColor(.white)

                            Picker("Иконки", selection: $iconStyleRaw) {
                                ForEach(PasscodeIconStyle.allCases) { item in Text(item.rawValue).tag(item.rawValue) }
                            }
                            .pickerStyle(.segmented)

                            Picker("Форма кнопок", selection: $buttonShapeRaw) {
                                ForEach(PasscodeButtonShape.allCases) { item in Text(item.rawValue).tag(item.rawValue) }
                            }
                            .pickerStyle(.segmented)

                            HStack(spacing: 10) {
                                Button(action: exportPasscodeJSON) {
                                    Label("В Файлы (.json)", systemImage: "folder.fill")
                                        .font(.caption).fontWeight(.bold).foregroundColor(btnText)
                                        .frame(maxWidth: .infinity).padding(12).background(accent).cornerRadius(12)
                                }
                                Button(action: exportPasscodeTendies) {
                                    Label("Пакет (.tendies)", systemImage: "archivebox.fill")
                                        .font(.caption).fontWeight(.bold).foregroundColor(.white)
                                        .frame(maxWidth: .infinity).padding(12)
                                        .liquidGlass(accent: accent, enabled: glass, highlighted: true, radius: 12)
                                }
                            }

                            if !exportStatus.isEmpty {
                                Text(exportStatus).font(.caption).foregroundColor(accent)
                            }

                            if let fileURL = exportedFileURL {
                                ShareLink(item: fileURL) {
                                    Label("СОХРАНИТЬ В «ФАЙЛЫ» (\(fileURL.lastPathComponent))", systemImage: "square.and.arrow.up")
                                        .font(.caption).fontWeight(.bold).foregroundColor(btnText)
                                        .frame(maxWidth: .infinity).padding(12).background(accent).cornerRadius(12)
                                }
                            }
                        }
                        .padding()
                        .liquidGlass(accent: accent, enabled: glass, highlighted: isPasscodeEnabled)

                        Text("ЭФФЕКТЫ И ЦВЕТА")
                            .font(.caption).fontWeight(.bold).foregroundColor(accent.opacity(0.8))

                        Toggle(isOn: $themeManager.isLiquidGlassEnabled) {
                            Text("Жидкое стекло (Liquid Glass)").fontWeight(.semibold).foregroundColor(.white)
                        }
                        .tint(accent).padding().liquidGlass(accent: accent, enabled: glass, highlighted: glass)

                        ForEach(AppThemeOption.allCases) { theme in
                            let isSelected = themeManager.current == theme
                            Button { themeManager.current = theme } label: {
                                HStack {
                                    Circle().fill(theme.accentColor).frame(width: 22, height: 22)
                                    Text(theme.rawValue).fontWeight(.semibold).foregroundColor(.white)
                                    Spacer()
                                    if isSelected { Image(systemName: "checkmark.circle.fill").foregroundColor(theme.accentColor) }
                                }
                                .padding().liquidGlass(accent: theme.accentColor, enabled: glass, highlighted: isSelected)
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Настройки")
            .preferredColorScheme(.dark)
        }
    }

    private func exportPasscodeJSON() {
        let cfg = PasscodePresetConfig(passcode: savedPasscode, iconStyle: iconStyleRaw, buttonShape: buttonShapeRaw, customTitle: customTitle)
        if let data = try? JSONEncoder().encode(cfg) {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let url = docs.appendingPathComponent("PasscodeTheme_\(Int(Date().timeIntervalSince1970)).json")
            try? data.write(to: url)
            exportedFileURL = url
            exportStatus = "Пресет готов! Жми кнопку ниже для сохранения в «Файлы»."
        }
    }

    private func exportPasscodeTendies() {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathComponent("PasscodeTheme.poster")
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        let dict: [String: Any] = ["Type": "PasscodeStyle", "IconStyle": iconStyleRaw, "ButtonShape": buttonShapeRaw, "Title": customTitle, "Generator": "MySigner v2.1"]
        if let plist = try? PropertyListSerialization.data(fromPropertyList: dict, format: .xml, options: 0) {
            try? plist.write(to: dir.appendingPathComponent("Passcode.plist"))
        }
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let out = docs.appendingPathComponent("PasscodeStyle_\(Int(Date().timeIntervalSince1970)).tendies")
        try? fm.removeItem(at: out)
        try? fm.zipItem(at: dir, to: out, shouldKeepParent: true)
        exportedFileURL = out
        exportStatus = "Пакет .tendies готов! Жми кнопку ниже для сохранения в «Файлы»."
    }
}
