import Foundation

public final class RestoreManager {
    private let provider: SystemFileAccessProvider
    private let backupDirectory: URL

    public init(provider: SystemFileAccessProvider, backupDirectory: URL? = nil) {
        self.provider = provider
        self.backupDirectory = backupDirectory ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("FullIslandBackups", isDirectory: true)
    }

    @discardableResult
    public func restore(_ record: ConfigBackupRecord) throws -> Bool {
        guard provider.canWrite(path: record.originalPath) else {
            throw SystemAccessError.denied("没有恢复目标的写入授权")
        }
        let backupURL = backupDirectory.appendingPathComponent(record.backupFileName)
        let data = try Data(contentsOf: backupURL)
        guard SafeConfigWriter.sha256(data) == record.sha256 else { throw SystemAccessError.backupFailed }
        try provider.write(path: record.originalPath, data: data)
        let restored = try provider.read(path: record.originalPath, maximumBytes: 16 * 1024 * 1024)
        guard SafeConfigWriter.sha256(restored) == record.sha256 else { throw SystemAccessError.verificationFailed }
        return true
    }
}
