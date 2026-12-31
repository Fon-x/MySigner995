import SwiftUI
import PhotosUI
import AVFoundation
import AVKit
import ZIPFoundation

enum WeatherOverlayType: String, CaseIterable, Identifiable {
    case none = "Нет"
    case snow = "Снег"
    case rain = "Дождь"
    case sparks = "Искры"
    var id: String { rawValue }
}

struct WallpaperLayerItem: Identifiable {
    let id = UUID()
    var title: String
    var symbol: String
    var color: Color
    var offsetX: CGFloat = 0
    var offsetY: CGFloat = 0
    var scale: CGFloat = 1.0
    var rotation: Double = 0
    var isMonoFont: Bool = false
}

struct WallpaperStudioView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var videoItem: PhotosPickerItem?
    @State private var videoURL: URL?
    @State private var player: AVPlayer?
    @State private var topColor: Color = .black
    @State private var bottomColor: Color = Color(red: 0.05, green: 0.2, blue: 0.3)
    @State private var weather: WeatherOverlayType = .snow
    @State private var layers: [WallpaperLayerItem] = [
        WallpaperLayerItem(title: "09:41", symbol: "", color: .white, offsetY: -130, scale: 1.6),
        WallpaperLayerItem(title: "iOS 27", symbol: "bolt.shield.fill", color: .cyan, offsetY: 115, scale: 1.0)
    ]
    @State private var selectedID: UUID?
    @State private var statusText = "Выбери пресет из Маркета или настрой слои"
    @State private var tendiesURL: URL?

    var body: some View {
        let accent = themeManager.current.accentColor
        let btnText = themeManager.current.buttonTextColor
        let glass = themeManager.isLiquidGlassEnabled

        NavigationStack {
            ZStack {
                LiquidGlassBackground(accent: accent, isGlass: glass)
                ScrollView {
                    VStack(spacing: 16) {
                        // Мини-Маркет готовых обоев
                        VStack(alignment: .leading, spacing: 8) {
                            Text("МАРКЕТ ЗАГОТОВОК ОБОЕВ")
                                .font(.caption).fontWeight(.bold).foregroundColor(accent.opacity(0.85))
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    marketPresetBtn("Новогодний снег", icon: "snowflake", accent: accent, glass: glass) {
                                        topColor = Color(red: 0.03, green: 0.08, blue: 0.22)
                                        bottomColor = Color(red: 0.08, green: 0.25, blue: 0.4)
                                        weather = .snow
                                        layers = [
                                            WallpaperLayerItem(title: "2027", symbol: "sparkles", color: .white, offsetY: -125, scale: 1.5),
                                            WallpaperLayerItem(title: "HAPPY NEW YEAR", symbol: "", color: .cyan, offsetY: -70, scale: 0.65, isMonoFont: true)
                                        ]
                                    }
                                    marketPresetBtn("Киберпанк Неон", icon: "bolt.fill", accent: accent, glass: glass) {
                                        topColor = Color(red: 0.15, green: 0.02, blue: 0.25)
                                        bottomColor = Color(red: 0.0, green: 0.25, blue: 0.3)
                                        weather = .sparks
                                        layers = [
                                            WallpaperLayerItem(title: "23:59", symbol: "", color: .yellow, offsetY: -125, scale: 1.6, isMonoFont: true),
                                            WallpaperLayerItem(title: "CYBER OS", symbol: "cpu.fill", color: .cyan, offsetY: 110, scale: 0.9, isMonoFont: true)
                                        ]
                                    }
                                    marketPresetBtn("Ночной дождь", icon: "cloud.rain.fill", accent: accent, glass: glass) {
                                        topColor = .black
                                        bottomColor = Color(red: 0.07, green: 0.12, blue: 0.18)
                                        weather = .rain
                                        layers = [
                                            WallpaperLayerItem(title: "04:20", symbol: "", color: .white.opacity(0.9), offsetY: -120, scale: 1.5),
                                            WallpaperLayerItem(title: "NIGHT MODE", symbol: "moon.stars.fill", color: .indigo, offsetY: 115, scale: 0.85)
                                        ]
                                    }
                                    marketPresetBtn("Чистый OLED", icon: "circle.lefthalf.filled", accent: accent, glass: glass) {
                                        topColor = .black
                                        bottomColor = .black
                                        weather = .none
                                        layers = [
                                            WallpaperLayerItem(title: "09:41", symbol: "", color: .white, offsetY: -130, scale: 1.6)
                                        ]
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)

                        // Предпросмотр экрана со слоями и погодой
                        ZStack {
                            RoundedRectangle(cornerRadius: 30)
                                .fill(LinearGradient(colors: [topColor, bottomColor], startPoint: .top, endPoint: .bottom))

                            if let player {
                                VideoPlayer(player: player)
                                    .disabled(true)
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 220, height: 440)
                                    .clipShape(RoundedRectangle(cornerRadius: 30))
                            }

                            if weather != .none {
                                WeatherParticleView(type: weather, accent: accent)
                                    .frame(width: 220, height: 440)
                                    .clipShape(RoundedRectangle(cornerRadius: 30))
                                    .allowsHitTesting(false)
                            }

                            ForEach($layers) { $item in
                                HStack(spacing: 6) {
                                    if !item.symbol.isEmpty { Image(systemName: item.symbol) }
                                    if !item.title.isEmpty { Text(item.title).fontWeight(.bold) }
                                }
                                .font(.system(size: 28, weight: .bold, design: item.isMonoFont ? .monospaced : .rounded))
                                .foregroundColor(item.color)
                                .scaleEffect(item.scale)
                                .rotationEffect(.degrees(item.rotation))
                                .offset(x: item.offsetX, y: item.offsetY)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(selectedID == item.id ? accent : .clear, lineWidth: 1.5))
                                .gesture(DragGesture().onChanged { v in
                                    selectedID = item.id
                                    item.offsetX += v.translation.width * 0.2
                                    item.offsetY += v.translation.height * 0.2
                                })
                                .onTapGesture { selectedID = item.id }
                            }
                        }
                        .frame(width: 220, height: 440)
                        .overlay(RoundedRectangle(cornerRadius: 30).stroke(accent, lineWidth: 2))

                        // Погода и кнопки добавления
                        VStack(spacing: 10) {
                            Picker("Погода", selection: $weather) {
                                ForEach(WeatherOverlayType.allCases) { w in Text(w.rawValue).tag(w) }
                            }
                            .pickerStyle(.segmented)

                            HStack {
                                PhotosPicker(selection: $videoItem, matching: .videos) {
                                    Text(videoURL == nil ? "Видео-фон" : "Сменить видео")
                                        .foregroundColor(.white).frame(maxWidth: .infinity).padding(11)
                                        .liquidGlass(accent: accent, enabled: glass, radius: 12)
                                }
                                .onChange(of: videoItem) { newItem in loadVideo(newItem) }

                                Button("+ Слой") {
                                    let newItem = WallpaperLayerItem(title: "CUSTOM", symbol: "flame.fill", color: accent)
                                    layers.append(newItem)
                                    selectedID = newItem.id
                                }
                                .fontWeight(.bold).foregroundColor(btnText).padding(11).background(accent).cornerRadius(12)
                            }
                        }
                        .padding(.horizontal)

                        // Редактор выбранного слоя
                        if let idx = layers.firstIndex(where: { $0.id == selectedID }) {
                            VStack(spacing: 10) {
                                HStack {
                                    TextField("Текст", text: $layers[idx].title).textFieldStyle(.roundedBorder)
                                    Toggle("Mono", isOn: $layers[idx].isMonoFont).labelsHidden().tint(accent)
                                    Button(role: .destructive) { layers.remove(at: idx); selectedID = nil } label: {
                                        Image(systemName: "trash")
                                    }
                                }
