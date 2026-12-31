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
                    VStack(alignment: .leading, spacing: 14) {
                        // Маркет пресетов пароля
                        Text("МАРКЕТ ЗАГОТОВОК ПАРОЛЯ")
                            .font(.caption).fontWeight(.bold).foregroundColor(accent.opacity(0.85))
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                presetChip("Кибер-Молния", icon: "bolt.fill", accent: accent, glass: glass) {
                                    iconStyleRaw = PasscodeIconStyle.bolt.rawValue
                                    buttonShapeRaw = PasscodeButtonShape.roundedSquare.rawValue
                                    customTitle = "ACCESS DENIED"
                                    glowIntensity = 0.9
                                    themeName = "CyberBolt"
                                }
                                presetChip("Корона VIP", icon: "crown.fill", accent: accent, glass: glass) {
                                    iconStyleRaw = PasscodeIconStyle.crown.rawValue
                                    buttonShapeRaw = PasscodeButtonShape.circle.rawValue
                                    customTitle = "VIP ДОСТУП"
                                    glowIntensity = 0.7
                                    themeName = "RoyalCrown"
                                }
                                presetChip("Адский Огонь", icon: "flame.fill", accent: accent, glass: glass) {
                                    iconStyleRaw = PasscodeIconStyle.flame.rawValue
                                    buttonShapeRaw = PasscodeButtonShape.capsule.rawValue
                                    customTitle = "FIRE LOCK"
                                    glowIntensity = 1.0
                                    themeName = "HellFire"
                                }
                                presetChip("Щит Секрет", icon: "shield.fill", accent: accent, glass: glass) {
                                    iconStyleRaw = PasscodeIconStyle.shield.rawValue
                                    buttonShapeRaw = PasscodeButtonShape.roundedSquare.rawValue
                                    customTitle = "ЗАЩИЩЕНО"
                                    glowIntensity = 0.3
                                    themeName = "CyberShield"
                                }
                            }
                        }

                        Toggle("Защита входа код-паролем", isOn: $isPasscodeEnabled)
                            .tint(accent).fontWeight(.semibold).foregroundColor(.white)
                            .padding().liquidGlass(accent: accent, enabled: glass, highlighted: isPasscodeEnabled)

                        VStack(spacing: 12) {
                            HStack(spacing: 16) {
                                ForEach(["1", "2", "3"], id: \.self) { num in
                                    VStack(spacing: 2) {
                                        Text(num).font(.title3).fontWeight(.bold).foregroundColor(.white)
                                        Image(systemName: style.filledSymbol).font(.system(size: 10)).foregroundColor(accent)
                                    }
                                    .frame(width: 64, height: 64)
                                    .liquidGlass(accent: accent, enabled: glass, highlighted: true, radius: shape.cornerRadius * 0.85)
                                    .shadow(color: accent.opacity(glowIntensity * 0.6), radius: 8)
                                }
                            }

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

                            TextField("Заголовок экрана", text: $customTitle)
                                .padding(10).background(Color.white.opacity(0.08)).cornerRadius(10).foregroundColor(.white)

                            HStack {
                                Text("Иконка кнопок").foregroundColor(.white)
                                Spacer()
                                Picker("Иконка", selection: $iconStyleRaw) {
                                    ForEach(PasscodeIconStyle.allCases) { item in Text(item.rawValue).tag(item.rawValue) }
                                }
                                .tint(accent)
                            }

                            Picker("Форма кнопок", selection: $buttonShapeRaw) {
                                ForEach(PasscodeButtonShape.allCases) { item in Text(item.rawValue).tag(item.rawValue) }
                            }
                            .pickerStyle(.segmented)

                            HStack {
                                Text("Неоновое свечение").font(.caption).foregroundColor(.white)
                                Slider(value: $glowIntensity, in: 0...1).tint(accent)
                            }

                            TextField("Название файла (.passthm)", text: $themeName)
                                .padding(10).background(Color.white.opacity(0.08)).cornerRadius(10).foregroundColor(.white)
                        }
                        .padding().liquidGlass(accent: accent, enabled: glass)

                        Button(action: buildPassthmFile) {
                            Text(isBuilding ? "РЕНДЕР КНОПОК 0–9..." : "СОБРАТЬ И СКАЧАТЬ .PASSTHM")
                                .fontWeight(.bold).foregroundColor(btnText)
                                .frame(maxWidth: .infinity).padding(14).background(accent).cornerRadius(14)
                        }
                        .disabled(isBuilding)

                        if !exportStatus.isEmpty { Text(exportStatus).font(.caption).foregroundColor(accent) }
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

    private func presetChip(_ title: String, icon: String, accent: Color, glass: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon).foregroundColor(accent)
                Text(title).font(.caption).fontWeight(.bold).foregroundColor(.white)
            }
            .padding(.horizontal, 12).padding(.vertical, 9)
            .liquidGlass(accent: accent, enabled: glass, radius: 12)
        }
    }

    @MainActor
    private func buildPassthmFile() {
        isBuilding = true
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
