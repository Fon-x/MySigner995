import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @State private var ipaURL: URL?
    @State private var p12URL: URL?
    @State private var provisionURL: URL?
    @State private var password: String = ""
    @State private var customBundleID: String = ""
    @State private var customAppName: String = ""
    @State private var activePicker: PickerTarget?
    @State private var isWorking: Bool = false
    @State private var statusMessage: String = "Выбери файлы для начала"
    @State private var signedFileURL: URL?
    @State private var alertMessage: String?

    enum PickerTarget: Identifiable {
        case ipa, p12, provision
        var id: Int { hashValue }
    }

    var body: some View {
        let accent = themeManager.current.accentColor
        let btnText = themeManager.current.buttonTextColor
        let glass = themeManager.isLiquidGlassEnabled

        NavigationStack {
            ZStack {
                LiquidGlassBackground(accent: accent, isGlass: glass)
                ScrollView {
                    VStack(spacing: 16) {
                        GlassPickerRow(title: "Файл (.ipa)", fileURL: ipaURL, accent: accent, btnText: btnText, glass: glass) { activePicker = .ipa }
                        GlassPickerRow(title: "Сертификат (.p12)", fileURL: p12URL, accent: accent, btnText: btnText, glass: glass) { activePicker = .p12 }
                        GlassPickerRow(title: "Профиль (.mobileprovision)", fileURL: provisionURL, accent: accent, btnText: btnText, glass: glass) { activePicker = .provision }

                        SecureField("Пароль от .p12", text: $password)
                            .padding().liquidGlass(accent: accent, enabled: glass, radius: 14).foregroundColor(.white)
                        TextField("Новое имя приложения", text: $customAppName)
                            .padding().liquidGlass(accent: accent, enabled: glass, radius: 14).foregroundColor(.white)
                        TextField("Новый Bundle ID", text: $customBundleID)
                            .autocapitalization(.none).disableAutocorrection(true)
                            .padding().liquidGlass(accent: accent, enabled: glass, radius: 14).foregroundColor(.white)

                        Button(action: runSigning) {
                            Text(isWorking ? "ИДЁТ СБОРКА..." : "ПОДПИСАТЬ IPA")
                                .fontWeight(.bold)
                                .foregroundColor(btnText)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background((ipaURL == nil || p12URL == nil || provisionURL == nil || isWorking) ? accent.opacity(0.35) : accent)
                                .cornerRadius(14)
                        }
                        .disabled(ipaURL == nil || p12URL == nil || provisionURL == nil || isWorking)

                        VStack(alignment: .leading, spacing: 10) {
                            Text(statusMessage).font(.subheadline).foregroundColor(.white)
                            if let readyURL = signedFileURL {
                                ShareLink(item: readyURL) {
                                    Text("СОХРАНИТЬ ГОТОВЫЙ IPA")
                                        .fontWeight(.bold).foregroundColor(btnText)
                                        .frame(maxWidth: .infinity).padding().background(accent).cornerRadius(12)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .liquidGlass(accent: accent, enabled: glass)
                    }
                    .padding()
                }
            }
            .navigationTitle("MySigner")
            .preferredColorScheme(.dark)
            .sheet(item: $activePicker) { target in
                FilePickerSheet { url in
                    switch target {
                    case .ipa: ipaURL = url
                    case .p12: p12URL = url
                    case .provision: provisionURL = url
                    }
                }
            }
            .alert("Ошибка", isPresented: Binding(get: { alertMessage != nil }, set: { if !$0 { alertMessage = nil } })) {
                Button("ОК", role: .cancel) {}
            } message: { Text(alertMessage ?? "") }
        }
    }

    private func runSigning() {
        guard let ipa = ipaURL, let p12 = p12URL, let prov = provisionURL else { return }
        isWorking = true
        signedFileURL = nil
        Task {
            do {
                let res = try await SignerBridge.signIPA(ipaURL: ipa, p12URL: p12, password: password, provisionURL: prov, newBundleID: customBundleID, newAppName: customAppName) { st in
                    Task { @MainActor in statusMessage = st }
                }
                await MainActor.run { signedFileURL = res; isWorking = false }
            } catch {
                await MainActor.run { alertMessage = error.localizedDescription; statusMessage = "Ошибка"; isWorking = false }
            }
        }
    }
}

struct GlassPickerRow: View {
    let title: String
    let fileURL: URL?
    let accent: Color
    let btnText: Color
    let glass: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack {
                Text(title).foregroundColor(.white).fontWeight(.medium)
                Spacer()
                Text(fileURL?.lastPathComponent ?? "Выбрать")
                    .font(.caption).fontWeight(.bold)
                    .foregroundColor(fileURL == nil ? btnText : accent)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(fileURL == nil ? accent : accent.opacity(0.22))
                    .cornerRadius(8).lineLimit(1)
            }
            .padding()
            .liquidGlass(accent: accent, enabled: glass, highlighted: fileURL != nil, radius: 14)
        }
    }
}

struct FilePickerSheet: UIViewControllerRepresentable {
    let onSelect: (URL) -> Void
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.item], asCopy: true)
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(onSelect: onSelect) }
    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onSelect: (URL) -> Void
        init(onSelect: @escaping (URL) -> Void) { self.onSelect = onSelect }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            if let first = urls.first { onSelect(first) }
        }
    }
}
