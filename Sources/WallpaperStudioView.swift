import SwiftUI
import PhotosUI
import AVFoundation
import AVKit
import ZIPFoundation

enum WeatherOverlayType: String, CaseIterable, Identifiable {
    case none = "Нет", snow = "Снег", rain = "Дождь", sparks = "Искры"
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
    @State private var statusText = "Выбери пресет или настрой слои"
    @State private var tendiesURL: URL?

    var body: some View {
        let accent = themeManager.current.accentColor
        let btnText = themeManager.current.buttonTextColor
        let glass = themeManager.isLiquidGlassEnabled

        NavigationStack {
            ZStack {
                LiquidGlassBackground(accent: accent, isGlass: glass)
                ScrollView {
                    VStack(spacing: 14) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                presetBtn("Снег 2027", "snowflake", accent, glass) {
                                    topColor = Color(red: 0.03, green: 0.08, blue: 0.22); bottomColor = .cyan.opacity(0.35); weather = .snow
                                    layers = [WallpaperLayerItem(title: "2027", symbol: "sparkles", color: .white, offsetY: -125, scale: 1.5)]
                                }
                                presetBtn("Киберпанк", "bolt.fill", accent, glass) {
                                    topColor = .purple.opacity(0.4); bottomColor = .cyan.opacity(0.3); weather = .sparks
                                    layers = [WallpaperLayerItem(title: "23:59", symbol: "", color: .yellow, offsetY: -125, scale: 1.6, isMonoFont: true)]
                                }
                                presetBtn("Дождь", "cloud.rain.fill", accent, glass) {
                                    topColor = .black; bottomColor = .blue.opacity(0.25); weather = .rain
                                    layers = [WallpaperLayerItem(title: "04:20", symbol: "moon.stars.fill", color: .white, offsetY: -120, scale: 1.4)]
                                }
                            }
                            .padding(.horizontal)
                        }

                        ZStack {
                            RoundedRectangle(cornerRadius: 30).fill(LinearGradient(colors: [topColor, bottomColor], startPoint: .top, endPoint: .bottom))
                            if let player {
                                VideoPlayer(player: player).disabled(true).aspectRatio(contentMode: .fill).frame(width: 220, height: 440).clipShape(RoundedRectangle(cornerRadius: 30))
                            }
                            if weather != .none {
                                WeatherParticleView(type: weather, accent: accent).frame(width: 220, height: 440).clipShape(RoundedRectangle(cornerRadius: 30)).allowsHitTesting(false)
                            }
                            ForEach($layers) { $item in
                                HStack(spacing: 6) {
                                    if !item.symbol.isEmpty { Image(systemName: item.symbol) }
                                    if !item.title.isEmpty { Text(item.title).fontWeight(.bold) }
                                }
                                .font(.system(size: 28, weight: .bold, design: item.isMonoFont ? .monospaced : .rounded))
                                .foregroundColor(item.color).scaleEffect(item.scale).rotationEffect(.degrees(item.rotation)).offset(x: item.offsetX, y: item.offsetY)
                                .gesture(DragGesture().onChanged { v in selectedID = item.id; item.offsetX += v.translation.width * 0.2; item.offsetY += v.translation.height * 0.2 })
                                .onTapGesture { selectedID = item.id }
                            }
                        }
                        .frame(width: 220, height: 440).overlay(RoundedRectangle(cornerRadius: 30).stroke(accent, lineWidth: 2))

                        Picker("Погода", selection: $weather) {
                            ForEach(WeatherOverlayType.allCases) { w in Text(w.rawValue).tag(w) }
                        }
                        .pickerStyle(.segmented).padding(.horizontal)

                        HStack {
                            PhotosPicker(selection: $videoItem, matching: .videos) {
                                Text(videoURL == nil ? "Видео-фон" : "Сменить").foregroundColor(.white).frame(maxWidth: .infinity).padding(11).liquidGlass(accent: accent, enabled: glass, radius: 12)
                            }
                            .onChange(of: videoItem) { newItem in loadVideo(newItem) }
                            Button("+ Слой") {
                                let newItem = WallpaperLayerItem(title: "CUSTOM", symbol: "flame.fill", color: accent)
                                layers.append(newItem); selectedID = newItem.id
                            }
                            .fontWeight(.bold).foregroundColor(btnText).padding(11).background(accent).cornerRadius(12)
                        }
                        .padding(.horizontal)

                        if let idx = layers.firstIndex(where: { $0.id == selectedID }) {
                            VStack(spacing: 8) {
                                HStack {
                                    TextField("Текст", text: $layers[idx].title).textFieldStyle(.roundedBorder)
                                    Toggle("Mono", isOn: $layers[idx].isMonoFont).labelsHidden().tint(accent)
                                    Button(role: .destructive) { layers.remove(at: idx); selectedID = nil } label: { Image(systemName: "trash") }
                                }
                                HStack {
                                    ColorPicker("Цвет", selection: $layers[idx].color).foregroundColor(.white)
                                    Slider(value: $layers[idx].scale, in: 0.4...2.5).tint(accent)
                                    Slider(value: $layers[idx].rotation, in: -180...180).tint(accent)
                                }
                            }
                            .padding().liquidGlass(accent: accent, enabled: glass, radius: 14).padding(.horizontal)
                        }

                        Button("СОБРАТЬ .TENDIES", action: buildTendies)
                            .fontWeight(.bold).foregroundColor(btnText).frame(maxWidth: .infinity).padding().background(accent).cornerRadius(14).padding(.horizontal)

                        Text(statusText).font(.footnote).foregroundColor(.white.opacity(0.75))
                        if let tendiesURL {
                            ShareLink(item: tendiesURL) {
                                Text("ОТКРЫТЬ В POCKET POSTER").fontWeight(.bold).foregroundColor(btnText).frame(maxWidth: .infinity).padding().background(accent).cornerRadius(14)
                            }
                            .padding(.horizontal)
                        }
                    }
                    .padding(.vertical)
                }
            }
            .navigationTitle("Обои").preferredColorScheme(.dark)
        }
    }

    private func presetBtn(_ title: String, _ icon: String, _ accent: Color, _ glass: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) { Image(systemName: icon).foregroundColor(accent); Text(title).font(.caption).fontWeight(.bold).foregroundColor(.white) }
                .padding(.horizontal, 12).padding(.vertical, 8).liquidGlass(accent: accent, enabled: glass, radius: 12)
        }
    }

    private func loadVideo(_ item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self) {
                let url = FileManager.default.temporaryDirectory.appendingPathComponent("wall.mp4")
                try? data.write(to: url)
                await MainActor.run { videoURL = url; let p = AVPlayer(url: url); p.isMuted = true; p.play(); player = p }
            }
        }
    }

    private func buildTendies() {
        Task {
            do {
                let fm = FileManager.default
                let dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathComponent("Custom.poster")
                try fm.createDirectory(at: dir, withIntermediateDirectories: true)
                if let vid = videoURL { try fm.copyItem(at: vid, to: dir.appendingPathComponent("wallpaper.mp4")) }
                let plist = try PropertyListSerialization.data(fromPropertyList: ["Generator": "MySigner v3.0", "Layers": layers.count], format: .xml, options: 0)
                try plist.write(to: dir.appendingPathComponent("Wallpaper.plist"))
                let out = fm.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Wallpaper_\(Int(Date().timeIntervalSince1970)).tendies")
                try? fm.removeItem(at: out)
                try fm.zipItem(at: dir, to: out, shouldKeepParent: true)
                await MainActor.run { tendiesURL = out; statusText = "Готово! Отправляй в Pocket Poster." }
            } catch {
                await MainActor.run { statusText = "Ошибка: \(error.localizedDescription)" }
            }
        }
    }
}

struct WeatherParticleView: View {
    let type: WeatherOverlayType
    let accent: Color
    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                for i in 0..<40 {
                    let seed = Double(i) * 19.7
                    let x = (sin(seed) * 0.5 + 0.5) * size.width
                    let speed = type == .rain ? 260.0 : (type == .sparks ? 70.0 : 95.0)
                    let y = (t * speed + seed * 30).truncatingRemainder(dividingBy: size.height)
                    let rect = CGRect(x: x, y: type == .sparks ? size.height - y : y, width: type == .rain ? 2 : 4, height: type == .rain ? 12 : 4)
                    context.fill(Path(ellipseIn: rect), with: .color(type == .sparks ? accent : .white.opacity(0.8)))
                }
            }
        }
    }
}

