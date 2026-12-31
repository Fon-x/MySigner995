import SwiftUI
import PhotosUI
import AVFoundation
import AVKit
import ZIPFoundation

struct WallpaperLayerItem: Identifiable {
    let id = UUID()
    var title: String
    var symbol: String
    var color: Color
    var offsetX: CGFloat = 0
    var offsetY: CGFloat = 0
    var scale: CGFloat = 1.0
}

struct WallpaperStudioView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var videoItem: PhotosPickerItem?
    @State private var videoURL: URL?
    @State private var player: AVPlayer?
    @State private var layers: [WallpaperLayerItem] = [
        WallpaperLayerItem(title: "09:41", symbol: "", color: .white, offsetY: -120, scale: 1.5),
        WallpaperLayerItem(title: "iOS 27", symbol: "bolt.shield.fill", color: .cyan, offsetY: 110, scale: 1.0)
    ]
    @State private var selectedID: UUID?
    @State private var statusText = "Настрой слои и нажми «Собрать»"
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
                        ZStack {
                            RoundedRectangle(cornerRadius: 30)
                                .fill(LinearGradient(colors: [.black, accent.opacity(0.35)], startPoint: .top, endPoint: .bottom))
                            if let player {
                                VideoPlayer(player: player)
                                    .disabled(true)
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 220, height: 440)
                                    .clipShape(RoundedRectangle(cornerRadius: 30))
                            }
                            ForEach($layers) { $item in
                                HStack(spacing: 6) {
                                    if !item.symbol.isEmpty { Image(systemName: item.symbol) }
                                    if !item.title.isEmpty { Text(item.title).fontWeight(.bold) }
                                }
                                .font(.title)
                                .foregroundColor(item.color)
                                .scaleEffect(item.scale)
                                .offset(x: item.offsetX, y: item.offsetY)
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

                        HStack {
                            PhotosPicker(selection: $videoItem, matching: .videos) {
                                Text(videoURL == nil ? "Выбрать видео" : "Сменить видео")
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(12)
                                    .liquidGlass(accent: accent, enabled: glass, radius: 12)
                            }
                            .onChange(of: videoItem) { newItem in loadVideo(newItem) }

                            Button("+ Слой") {
                                let newItem = WallpaperLayerItem(title: "CUSTOM", symbol: "flame.fill", color: accent)
                                layers.append(newItem)
                                selectedID = newItem.id
                            }
                            .fontWeight(.bold)
                            .foregroundColor(btnText)
                            .padding(12)
                            .background(accent)
                            .cornerRadius(12)
                        }
                        .padding(.horizontal)

                        if let idx = layers.firstIndex(where: { $0.id == selectedID }) {
                            VStack(spacing: 10) {
                                TextField("Текст", text: $layers[idx].title)
                                    .textFieldStyle(.roundedBorder)
                                HStack {
                                    ColorPicker("Цвет", selection: $layers[idx].color).foregroundColor(.white)
                                    Slider(value: $layers[idx].scale, in: 0.5...2.5).tint(accent)
                                    Button(role: .destructive) { layers.remove(at: idx); selectedID = nil } label: {
                                        Image(systemName: "trash")
                                    }
                                }
                            }
                            .padding()
                            .liquidGlass(accent: accent, enabled: glass, radius: 14)
                            .padding(.horizontal)
                        }

                        Button(action: buildTendies) {
                            Text("СОБРАТЬ .TENDIES ДЛЯ POCKET POSTER")
                                .fontWeight(.bold)
                                .foregroundColor(btnText)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(accent)
                                .cornerRadius(14)
                        }
                        .padding(.horizontal)

                        Text(statusText).font(.footnote).foregroundColor(.white.opacity(0.75))

                        if let tendiesURL {
                            ShareLink(item: tendiesURL) {
                                Text("ОТКРЫТЬ В POCKET POSTER")
                                    .fontWeight(.bold)
                                    .foregroundColor(btnText)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(accent)
                                    .cornerRadius(14)
                            }
                            .padding(.horizontal)
                        }
                    }
                    .padding(.vertical)
                }
            }
            .navigationTitle("Студия обоев")
            .preferredColorScheme(.dark)
        }
    }

    private func loadVideo(_ item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self) {
                let url = FileManager.default.temporaryDirectory.appendingPathComponent("wall.mp4")
                try? data.write(to: url)
                await MainActor.run {
                    videoURL = url
                    let p = AVPlayer(url: url)
                    p.isMuted = true
                    p.play()
                    player = p
                }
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
                let plist = try PropertyListSerialization.data(fromPropertyList: ["Generator": "MySigner", "Layers": layers.count], format: .xml, options: 0)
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
