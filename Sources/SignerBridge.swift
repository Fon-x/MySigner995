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

        onStatus("2/4 Подготавливаем параметры...")
        let trimmedID = newBundleID.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedName = newAppName.trimmingCharacters(in: .whitespacesAndNewlines)

        onStatus("3/4 Криптографическая подпись ZSign...")
        let signSuccess: Bool = await withCheckedContinuation { continuation in
            Zsign.sign(
                appPath: appURL.path,
                provisionPath: provisionURL.path,
                p12Path: p12URL.path,
                p12Password: password,
                entitlementsPath: "",
                customIdentifier: trimmedID,
                customName: trimmedName,
                customVersion: ""
            ) { success, _ in
                continuation.resume(returning: success)
            }
        }

        if !signSuccess {
            throw SignerError.signFailed("Неверный пароль от .p12 или сертификат отозван")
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
