import SwiftUI

@main
struct MySignerApp: App {
    @StateObject private var themeManager = ThemeManager()

    init() {
        UITabBar.appearance().backgroundColor = UIColor.black
        UITabBar.appearance().barTintColor = UIColor.black
    }

    var body: some Scene {
        WindowGroup {
            TabView {
                ContentView()
                    .tabItem {
                        Label("Сайнер", systemImage: "signature")
                    }

                WallpaperStudioView()
                    .tabItem {
                        Label("Студия обоев", systemImage: "sparkles.rectangle.stack")
                    }

                SettingsView()
                    .tabItem {
                        Label("Настройки", systemImage: "slider.horizontal.3")
                    }
            }
            .environmentObject(themeManager)
            .tint(themeManager.current.accentColor)
            .preferredColorScheme(.dark)
        }
    }
}
