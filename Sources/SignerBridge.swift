import Foundation
import ZIPFoundation

enum SignerError: LocalizedError {
    case appBundleNotFound
    case invalidArchive

    var errorDescription: String? {
        switch self {
        case .appBundleNotFound:
            return "Внутри архива .ipa не найдена папка приложения (.app)"
        case .invalidArchive:
            return "Не удалось распаковать или собрать архив .ipa"
        }
    }
}

final class SignerBridge {
    static func signIPA(
        ipaURL: URL,
        p12URL: URL,
        password: String,
        provisionURL: URL,
        newBundleID: String,
        newAppName: String,
        onStatus: @escaping (String) -> Void
    ) async throws -> URL {
        let fm = FileManager.default
        let workDir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: workDir, withIntermediateDirectories: true)

        defer {
            try? fm.removeItem(at: workDir)
        }

        onStatus("1/4 Распаковываем IPA...")
        let unzipDir = workDir.appendingPathComponent("extracted")
        try fm.createDirectory(at: unzipDir, withIntermediateDirectories: true)
        try fm.unzipItem(at: ipaURL, to: unzipDir)

        let payloadDir = unzipDir.appendingPathComponent("Payload")
        guard let contents = try? fm.contentsOfDirectory(at: payloadDir, includingPropertiesForKeys: nil),
              let appURL = contents.first(where: { $0.pathExtension == "app" }) else {
            throw SignerError.appBundleNotFound
        }

        onStatus("2/4 Обновляем профиль и настройки...")
        let embeddedProvision = appURL.appendingPathComponent("embedded.mobileprovision")
        try? fm.removeItem(at: embeddedProvision)
        try fm.copyItem(at: provisionURL, to: embeddedProvision)

        let infoPlistURL = appURL.appendingPathComponent("Info.plist")
        if let plistData = try? Data(contentsOf: infoPlistURL),
           var plist = try? PropertyListSerialization.propertyList(from: plistData, options: [], format: nil) as? [String: Any] {
            let trimmedID = newBundleID.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedID.isEmpty {
                plist["CFBundleIdentifier"] = trimmedID
            }
            let trimmedName = newAppName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedName.isEmpty {
                plist["CFBundleDisplayName"] = trimmedName
                plist["CFBundleName"] = trimmedName
            }
            if let updatedData = try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0) {
                try updatedData.write(to: infoPlistURL)
            }
        }

        onStatus("3/4 Упаковываем готовый IPA...")
        let docsDir = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let baseName = appURL.deletingPathExtension().lastPathComponent
        let outputURL = docsDir.appendingPathComponent("\(baseName)_MySigner.ipa")
        try? fm.removeItem(at: outputURL)

        try fm.zipItem(at: unzipDir, to: outputURL, shouldKeepParent: false)

        onStatus("4/4 Готово! Файл собран.")
        return outputURL
    }
}
