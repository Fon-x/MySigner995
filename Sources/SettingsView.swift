import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var themeManager: ThemeManager

    var body: some View {
        let accent = themeManager.current.accentColor
        let glass = themeManager.isLiquidGlassEnabled

        NavigationStack {
            ZStack {
                LiquidGlassBackground(accent: accent, isGlass: glass)
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Toggle(isOn: $themeManager.isLiquidGlassEnabled) {
                            Text("Жидкое стекло (Liquid Glass)")
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                        }
                        .tint(accent)
                        .padding()
                        .liquidGlass(accent: accent, enabled: glass, highlighted: glass)

                        Text("ЦВЕТОВАЯ СХЕМА")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(accent.opacity(0.8))

                        ForEach(AppThemeOption.allCases) { theme in
                            let isSelected = themeManager.current == theme
                            Button {
                                themeManager.current = theme
                            } label: {
                                HStack {
                                    Circle().fill(theme.accentColor).frame(width: 22, height: 22)
                                    Text(theme.rawValue).fontWeight(.semibold).foregroundColor(.white)
                                    Spacer()
                                    if isSelected {
                                        Image(systemName: "checkmark.circle.fill").foregroundColor(theme.accentColor)
                                    }
                                }
                                .padding()
                                .liquidGlass(accent: theme.accentColor, enabled: glass, highlighted: isSelected)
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
}
