import Foundation
import CryptoKit

public struct ConfigBackupRecord: Codable, Identifiable {
    public let id: UUID
    public let originalPath: String
    public let backupFileName: String
    public let sha256: String
    public let byteCount: Int
    public let createdAt: Date
}

public struct VerifiedWriteResult {
    public let backup: ConfigBackupRecord
    public let newSHA256: String
    public let verified: Bool
}

public final class SafeConfigWriter {
    private let provider: SystemFileAccessProvider
    private let backupDirectory: URL

    public init(provider: SystemFileAccessProvider, backupDirectory: URL? = nil) throws {
        self.provider = provider
        let base = backupDirectory ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("FullIslandBackups", isDirectory: true)
        self.backupDirectory = base
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
    }

    /// 先比对原文件摘要，再备份，写入后回读校验。任何前置步骤失败都会停止。
    public func write(path: String, data: Data, expectedOriginalSHA256: String) throws -> VerifiedWriteResult {
        guard provider.canRead(path: path), provider.canWrite(path: path) else {
            throw SystemAccessError.denied("目标文件没有完整读写授权")
        }
        let original = try provider.read(path: path, maximumBytes: 16 * 1024 * 1024)
        let originalHash = Self.sha256(original)
        guard originalHash == expectedOriginalSHA256 else { throw SystemAccessError.changedSinceInspection }

        let backupName = "\(UUID().uuidString).backup"
        let backupURL = backupDirectory.appendingPathComponent(backupName)
        do {
            try original.write(to: backupURL, options: .atomic)
            let check = try Data(contentsOf: backupURL)
            guard Self.sha256(check) == originalHash else { throw SystemAccessError.backupFailed }
        } catch { throw SystemAccessError.backupFailed }

        let record = ConfigBackupRecord(id: UUID(), originalPath: path, backupFileName: backupName,
                                        sha256: originalHash, byteCount: original.count, createdAt: Date())
        do {
            try provider.write(path: path, data: data)
            let written = try provider.read(path: path, maximumBytes: 16 * 1024 * 1024)
            guard written == data else { throw SystemAccessError.verificationFailed }
            return VerifiedWriteResult(backup: record, newSHA256: Self.sha256(written), verified: true)
        } catch {
            // 尝试恢复已验证备份；若恢复也失败，原始错误仍不会被伪装成成功。
            if let backup = try? Data(contentsOf: backupURL) { try? provider.write(path: path, data: backup) }
            throw error
        }
    }

    public static func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
