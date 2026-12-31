import SwiftUI

@main
struct MySignerApp: App {
    @StateObject private var themeManager = ThemeManager()
    @AppStorage("app_passcode_enabled") private var isPasscodeEnabled = false
    @State private var isUnlocked = false

    var body: some Scene {
        WindowGroup {
            Group {
                if isPasscodeEnabled && !isUnlocked {
                    LockScreenView(isUnlocked: $isUnlocked)
                } else {
                    TabView {
                        ContentView()
                            .tabItem { Label("Сайнер", systemImage: "signature") }
                        WallpaperStudioView()
                            .tabItem { Label("Обои", systemImage: "sparkles.rectangle.stack") }
                        PasscodeStudioView()
                            .tabItem { Label("Пароль", systemImage: "lock.shield.fill") }
                        DialerStudioView()
                            .tabItem { Label("Звонилка", systemImage: "phone.circle.fill") }
                        SettingsView()
                            .tabItem { Label("Настройки", systemImage: "slider.horizontal.3") }
                    }
                }
            }
            .environmentObject(themeManager)
            .tint(themeManager.current.accentColor)
            .preferredColorScheme(.dark)
        }
    }
}
