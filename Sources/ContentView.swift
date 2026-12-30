import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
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
        NavigationView {
            Form {
                Section(header: Text("1. Файлы для подписи")) {
                    PickerRow(title: "Файл игры/программы (.ipa)", fileURL: ipaURL) {
                        activePicker = .ipa
                    }
                    PickerRow(title: "Сертификат (.p12)", fileURL: p12URL) {
                        activePicker = .p12
                    }
                    PickerRow(title: "Профиль (.mobileprovision)", fileURL: provisionURL) {
                        activePicker = .provision
                    }
                }

                Section(header: Text("2. Данные сертификата и настройки")) {
                    SecureField("Пароль от сертификата .p12", text: $password)

                    TextField("Новое имя приложения (необязательно)", text: $customAppName)

                    TextField("Новый Bundle ID (необязательно)", text: $customBundleID)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }

                Section {
                    Button(action: runSigning) {
                        HStack {
                            Spacer()
                            if isWorking {
                                ProgressView()
                                    .padding(.trailing, 8)
                            }
                            Text(isWorking ? "Идёт подпись..." : "Подписать IPA")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(ipaURL == nil || p12URL == nil || provisionURL == nil || isWorking)
                }

                Section(header: Text("Результат")) {
                    Text(statusMessage)
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    if let readyURL = signedFileURL {
                        ShareLink(item: readyURL) {
                            Label("Сохранить или отправить готовый IPA", systemImage: "square.and.arrow.up")
                                .foregroundColor(.blue)
                                .fontWeight(.medium)
                        }
                    }
                }
            }
            .navigationTitle("MySigner")
            .sheet(item: $activePicker) { target in
                FilePickerSheet { pickedURL in
                    switch target {
                    case .ipa: ipaURL = pickedURL
                    case .p12: p12URL = pickedURL
                    case .provision: provisionURL = pickedURL
                    }
                }
            }
            .alert("Ошибка", isPresented: Binding(
                get: { alertMessage != nil },
                set: { if !$0 { alertMessage = nil } }
            )) {
                Button("Понятно", role: .cancel) {}
            } message: {
                Text(alertMessage ?? "")
            }
        }
    }

    private func runSigning() {
        guard let ipa = ipaURL, let p12 = p12URL, let prov = provisionURL else { return }
        isWorking = true
        signedFileURL = nil

        Task {
            do {
                let resultURL = try await SignerBridge.signIPA(
                    ipaURL: ipa,
                    p12URL: p12,
                    password: password,
                    provisionURL: prov,
                    newBundleID: customBundleID,
                    newAppName: customAppName
                ) { status in
                    Task { @MainActor in
                        statusMessage = status
                    }
                }
                await MainActor.run {
                    signedFileURL = resultURL
                    isWorking = false
                }
            } catch {
                await MainActor.run {
                    alertMessage = error.localizedDescription
                    statusMessage = "Не удалось подписать"
                    isWorking = false
                }
            }
        }
    }
}

struct PickerRow: View {
    let title: String
    let fileURL: URL?
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack {
                Text(title)
                    .foregroundColor(.primary)
                Spacer()
                Text(fileURL?.lastPathComponent ?? "Выбрать")
                    .foregroundColor(fileURL == nil ? .blue : .green)
                    .lineLimit(1)
            }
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

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelect: onSelect)
    }

    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onSelect: (URL) -> Void
        init(onSelect: @escaping (URL) -> Void) { self.onSelect = onSelect }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            if let first = urls.first {
                onSelect(first)
            }
        }
    }
}
