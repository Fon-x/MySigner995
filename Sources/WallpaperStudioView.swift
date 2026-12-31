import SwiftUI
import PhotosUI
import AVFoundation
import AVKit
import ZIPFoundation

struct WallpaperLayerItem: Identifiable {
    let id = UUID()
    var type: LayerType
    var text: String = "MySigner"
    var symbolName: String = "sparkles"
    var color: Color = .white
    var fontSize: CGFloat = 32
    var offsetX: CGFloat = 0
    var offsetY: CGFloat = 0
    var scale: CGFloat = 1.0

    enum LayerType: String, CaseIterable {
        case clock = "Часы"
        case text = "Текст"
        case sticker = "Иконка"
    }
}

struct WallpaperStudioView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var selectedVideoItem: PhotosPickerItem?
    @State private var videoURL: URL?
    @State private var player: AVPlayer?

    @State private var bgColorTop: Color = Color(red: 0.08, green: 0.05, blue: 0.18)
    @State private var bgColorBottom: Color = Color(red: 0.02, green: 0.18, blue: 0.25)

    @State private var layers: [WallpaperLayerItem] = [
        WallpaperLayerItem(type: .clock, fontSize: 64, offsetY: -130),
        WallpaperLayerItem(type: .text, text: "iOS 27 • CUSTOM", color: .cyan, fontSize: 16, offsetY: -75),
        WallpaperLayerItem(type: .sticker, symbolName: "bolt.shield.fill", color: .green, fontSize: 40, offsetY: 120)
    ]

    @State private var selectedLayerID: UUID?
    @State private var isExporting = false
    @State private var statusText = "Настрой слои и нажми «Собрать обои»"
    @State private var exportedTendiesURL: URL?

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
                            RoundedRectangle(cornerRadius: 32)
                                .fill(
                                    LinearGradient(
                                        colors: [bgColorTop, bgColorBottom],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )

                            if let player = player {
                                VideoPlayer(player: player)
                                    .disabled(true)
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 230, height: 460)
                                    .clipShape(RoundedRectangle(cornerRadius: 32))
                            }

                            ForEach($layers) { $layer in
                                layerView(layer: layer)
                                    .scaleEffect(layer.scale)
                                    .offset(x: layer.offsetX, y: layer.offsetY)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(selectedLayerID == layer.id ? accent : Color.clear, lineWidth: 1.5)
                                    )
                                    .gesture(
                                        DragGesture()
                                            .onChanged { value in
                                                selectedLayerID = layer.id
                                                layer.offsetX += value.translation.width * 0.2
                                                layer.offsetY += value.translation.height * 0.2
                                            }
                                    )
                                    .onTapGesture {
                                        selectedLayerID = layer.id
                                    }
                            }
                        }
                        .frame(width: 230, height: 460)
                        .overlay(
                            RoundedRectangle(cornerRadius: 32)
                                .stroke(accent.opacity(0.45), lineWidth: 2)
                        )

                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                PhotosPicker(selection: $selectedVideoItem, matching: .videos) {
                                    Label(videoURL == nil ? "Выбрать видео" : "Сменить видео", systemImage: "film.stack")
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(12)
                                        .liquidGlass(accent: accent, enabled: glass, radius: 12)
                                }
                                .onChange(of: selectedVideoItem) { newItem in
                                    loadSelectedVideo(item: newItem)
                                }

                                Menu {
                                    Button("Добавить текст") {
                                        let newL = WallpaperLayerItem(type: .text, text: "НОВЫЙ СЛОЙ", color: .white, fontSize: 22)
                                        layers.append(newL)
                                        selectedLayerID = newL.id
                                    }
                                    Button("Добавить иконку") {
                                        let newL = WallpaperLayerItem(type: .sticker, symbolName: "flame.fill", color: .orange, fontSize: 38)
                                        layers.append(newL)
                                        selectedLayerID = newL.id
                                    }
                                    Button("Добавить часы") {
                                        let newL = WallpaperLayerItem(type: .clock, fontSize: 54)
                                        layers.append(newL)
                                        selectedLayerID = newL.id
                                    }
                                } label: {
                                    Label("+ Слой", systemImage: "square.stack.3d.up.fill")
                                        .foregroundColor(btnText)
                                        .fontWeight(.bold)
                                        .padding(12)
                                        .background(accent)
                                        .cornerRadius(12)
                                }
                            }

                            if let index = layers.firstIndex(where: { $0.id == selectedLayerID }) {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        Text("Слой: \(layers[index].type.rawValue)")
                                            .font(.headline)
                                            .foregroundColor(.white)
                                        Spacer()
                                        Button(role: .destructive) {
                                            layers.remove(at: index)
                                            selectedLayerID = nil
                                        } label: {
                                            Image(systemName: "trash")
                                        }
                                    }

                                    if layers[index].type == .text {
                                        TextField("Текст слоя", text: $layers[index].text)
                                            .textFieldStyle(.roundedBorder)
                                    }

                                    if layers[index].type == .sticker {
                                        Picker("Иконка", selection: $layers[index].symbolName) {
                                            Text("Молния").tag("bolt.shield.fill")
                                            Text("Огонь").tag("flame.fill")
                                            Text("Звезда").tag("star.fill")
                                            Text("Сердце").tag("heart.fill")
                                            Text("Корона").tag("crown.fill")
                                        }
                                        .pickerStyle(.segmented)
                                    }

                                    HStack {
                                        ColorPicker("Цвет", selection: $layers[index].color)
                                            .foregroundColor(.white)
                                        Spacer()
                                        Text("Размер").foregroundColor(.white)
                                        Slider(value: $layers[index].scale, in: 0.5...2.2)
                                            .tint(accent)
                                            .frame(width: 110)
                                    }
                                }
                                .padding()
                                .liquidGlass(accent: accent, enabled: glass, radius: 16)
                            } else {
                                HStack {
                                    ColorPicker("Верх фона", selection: $bgColorTop).foregroundColor(.white)
                                    ColorPicker("Низ фона", selection: $bgColorBottom).foregroundColor(.white)
                                }
                                .padding()
                                .liquidGlass(accent: accent, enabled: glass, radius: 16)
                            }

                            Button(action: exportForPocketPoster) {
                                HStack {
                                    Spacer()
