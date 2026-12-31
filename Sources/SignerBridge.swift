import Foundation
import ZIPFoundation
import ZsignSwift

enum SignerError: LocalizedError {
    case appBundleNotFound
    case signFailed(String)

    var errorDescription: String? {
        switch self {
        case .appBundleNotFound:
            return "Внутри .ipa не найдена папка приложения (.app)"
        case .signFailed(let reason):
            return "Ошибка подписи ZSign: \(reason)"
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

        onStatus("2/4 Обновляем Info.plist и настройки...")
        let infoPlistURL = appURL.appendingPathComponent("Info.plist")
        var finalBundleID = "com.mysigner.signed"

        if let plistData = try? Data(contentsOf: infoPlistURL),
           var plist = try? PropertyListSerialization.propertyList(from: plistData, options: [], format: nil) as? [String: Any] {
            if let currentID = plist["CFBundleIdentifier"] as? String {
                finalBundleID = currentID
            }
            let trimmedID = newBundleID.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedID.isEmpty {
                plist["CFBundleIdentifier"] = trimmedID
                finalBundleID = trimmedID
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

        onStatus("3/4 Криптографическая подпись ZSign...")
        let signSuccess = Zsign.sign(
            appPath: appURL.path,
            provisionPath: provisionURL.path,
            p12Path: p12URL.path,
            p12Password: password,
            entitlementsPath: "",
            customIdentifier: finalBundleID,
            customName: newAppName.trimmingCharacters(in: .whitespacesAndNewlines),
            customVersion: ""
        )

        if !signSuccess {
            throw SignerError.signFailed("Проверь пароль от .p12 или совместимость сертификата")
        }

        onStatus("4/4 Упаковываем подписанный IPA...")
        let docsDir = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let baseName = appURL.deletingPathExtension().lastPathComponent
        let outputURL = docsDir.appendingPathComponent("\(baseName)_Signed_v2.ipa")
        try? fm.removeItem(at: outputURL)

        try fm.zipItem(at: unzipDir, to: outputURL, shouldKeepParent: false)

        onStatus("Готово! Приложение подписано через ZSign.")
        return outputURL
    }
}
