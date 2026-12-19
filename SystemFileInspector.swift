import Foundation
import CryptoKit

public struct FileInspection: Codable {
    public let path: String
    public let byteCount: Int
    public let sha256: String
    public let readable: Bool
    public let writable: Bool
    public let inspectedAt: Date
}

public final class SystemFileInspector {
    private let provider: SystemFileAccessProvider
    public init(provider: SystemFileAccessProvider) { self.provider = provider }

    public func inspect(path: String, maximumBytes: Int = 8 * 1024 * 1024) throws -> FileInspection {
        guard provider.canRead(path: path) else { throw SystemAccessError.denied("没有读取授权") }
        let data = try provider.read(path: path, maximumBytes: maximumBytes)
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        return FileInspection(path: path, byteCount: data.count, sha256: digest,
                              readable: true, writable: provider.canWrite(path: path), inspectedAt: Date())
    }
}
