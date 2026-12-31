import SwiftUI
import ZIPFoundation

struct PasscodeStudioView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @AppStorage("app_passcode_enabled") private var isPasscodeEnabled = false
    @AppStorage("app_passcode_value") private var savedPasscode = "1234"
    @AppStorage("app_passcode_icon") private var iconStyleRaw = PasscodeIconStyle.bolt.rawValue
    @AppStorage("app_passcode_shape") private var buttonShapeRaw = PasscodeButtonShape.circle.rawValue
    @AppStorage("app_passcode_title") private var customTitle = "ВВЕДИ КОД-ПАРОЛЬ"

    @State private var themeName = "MyCustomTheme"
    @State private var exportedFileURL: URL?
    @State private var exportStatus = ""
    @State private var isBuilding = false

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
                        Toggle(isOn: $isPasscodeEnabled) {
                            Text("Защита входа код-паролем").fontWeight(.semibold).foregroundColor(.white)
                        }
                        .tint(accent).padding().liquidGlass(accent: accent, enabled: glass, highlighted: isPasscodeEnabled)

                        VStack(spacing: 14) {
                            Text("ЖИВОЙ ПРЕДПРОСМОТР КНОПОК")
                                .font(.caption).fontWeight(.bold).foregroundColor(accent.opacity(0.8))

                            HStack(spacing: 16) {
                                ForEach(["1", "2", "3"], id: \.self) { num in
                                    VStack(spacing: 2) {
                                        Text(num).font(.title3).fontWeight(.bold).foregroundColor(.white)
                                        Image(systemName: style.filledSymbol).font(.system(size: 10)).foregroundColor(accent)
                                    }
                                    .frame(width: 64, height: 64)
                                    .liquidGlass(accent: accent, enabled: glass, highlighted: true, radius: shape.cornerRadius * 0.85)
                                }
                            }

                            TextField("Название файла (.passthm)", text: $themeName)
                                .padding(10).background(Color.white.opacity(0.08)).cornerRadius(10).foregroundColor(.white)

                            HStack {
                                Text("Код входа (4 цифры):").foregroundColor(.white.opacity(0.85))
                                Spacer()
                                TextField("1234", text: $savedPasscode)
                                    .keyboardType(.numberPad).multilineTextAlignment(.trailing)
                                    .frame(width: 90).padding(8).background(Color.white.opacity(0.1)).cornerRadius(8).foregroundColor(accent)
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
                        }
                        .padding().liquidGlass(accent: accent, enabled: glass)

                        Button(action: buildPassthmFile) {
                            HStack {
                                Spacer()
                                if isBuilding { ProgressView().tint(btnText).padding(.trailing, 6) }
                                Text(isBuilding ? "РЕНДЕР КНОПОК 0–9..." : "СОБРАТЬ И СКАЧАТЬ .PASSTHM")
                                    .fontWeight(.bold).foregroundColor(btnText)
                                Spacer()
                            }
                            .padding(14).background(accent).cornerRadius(14)
                        }
                        .disabled(isBuilding)

                        if !exportStatus.isEmpty {
                            Text(exportStatus).font(.caption).foregroundColor(accent)
                        }

                        if let fileURL = exportedFileURL {
                            ShareLink(item: fileURL) {
                                Label("СОХРАНИТЬ В «ФАЙЛЫ» (\(fileURL.lastPathComponent))", systemImage: "square.and.arrow.up")
                                    .font(.caption).fontWeight(.bold).foregroundColor(btnText)
                                    .frame(maxWidth: .infinity).padding(14).background(accent).cornerRadius(14)
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Пароль")
            .preferredColorScheme(.dark)
        }
    }

    @MainActor
    private func buildPassthmFile() {
        isBuilding = true
        exportStatus = "Генерируем PNG-кнопки 0–9 и архив .passthm..."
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

            let renderer = ImageRenderer(content: buttonView)
            renderer.scale = 1.0
            if let uiImage = renderer.uiImage, let pngData = uiImage.pngData() {
                try? pngData.write(to: bundleDir.appendingPathComponent("\(digit).png"))
            }
        }

        let cleanName = themeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "MyCustomTheme" : themeName.trimmingCharacters(in: .whitespacesAndNewlines)
        let infoDict: [String: Any] = ["Name": cleanName, "Author": "MySigner User", "IconStyle": iconStyleRaw, "ButtonShape": buttonShapeRaw, "Generator": "MySigner v2.1"]
        if let plistData = try? PropertyListSerialization.data(fromPropertyList: infoDict, format: .xml, options: 0) {
            try? plistData.write(to: bundleDir.appendingPathComponent("Info.plist"))
        }

        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let safeFileName = cleanName.replacingOccurrences(of: " ", with: "_")
        let outURL = docs.appendingPathComponent("\(safeFileName).passthm")
        try? fm.removeItem(at: outURL)

        do {
            try fm.zipItem(at: bundleDir, to: outURL, shouldKeepParent: false)
            exportedFileURL = outURL
            exportStatus = "Файл \(safeFileName).passthm готов! Жми кнопку ниже для сохранения в «Файлы»."
        } catch {
            exportStatus = "Ошибка упаковки: \(error.localizedDescription)"
        }
        isBuilding = false
    }
}
