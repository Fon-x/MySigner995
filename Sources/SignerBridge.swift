import Foundation
import ZIPFoundation
import ZSign

enum SignerError: LocalizedError {
    case appNotFound
    case signFailed

    var errorDescription: String? {
        switch self {
        case .appNotFound:
            return "Внутри архива .ipa не найдена папка приложения (.app)."
        case .signFailed:
            return "Ошибка подписи. Проверь правильность пароля от .p12 и сам сертификат."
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
        let tempDir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: tempDir) }

        onStatus("Распаковываем IPA...")
        let extractDir = tempDir.appendingPathComponent("extracted")
        try fm.unzipItem(at: ipaURL, to: extractDir)

        let payloadDir = extractDir.appendingPathComponent("Payload")
        guard let appURL = try fm.contentsOfDirectory(at: payloadDir, includingPropertiesForKeys: nil)
            .first(where: { $0.pathExtension == "app" }) else {
            throw SignerError.appNotFound
        }

        let localP12 = tempDir.appendingPathComponent("cert.p12")
        let localProv = tempDir.appendingPathComponent("profile.mobileprovision")
        try fm.copyItem(at: p12URL, to: localP12)
        try fm.copyItem(at: provisionURL, to: localProv)

        onStatus("Подписываем сертификатом...")
        let cleanBundleID = newBundleID.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanAppName = newAppName.trimmingCharacters(in: .whitespacesAndNewlines)

        let success = ZSign.sign(
            appPath: appURL.path,
            provisionPath: localProv.path,
            p12Path: localP12.path,
            p12Password: password,
            entitlementsPath: "",
            customIdentifier: cleanBundleID,
            customName: cleanAppName,
            customVersion: "",
            adhoc: false,
            removeProvision: false
        )

        guard success else {
            throw SignerError.signFailed
        }

        onStatus("Собираем готовый IPA...")
        let docsDir = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let baseName = appURL.deletingPathExtension().lastPathComponent
        let outputURL = docsDir.appendingPathComponent("\(baseName)_signed.ipa")
        try? fm.removeItem(at: outputURL)

        try fm.zipItem(at: payloadDir, to: outputURL, shouldKeepParent: true)
        onStatus("Готово! Файл подписан.")
        return outputURL
    }
}
