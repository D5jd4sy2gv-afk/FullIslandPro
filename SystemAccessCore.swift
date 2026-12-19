import Foundation

public enum SystemAccessRoute: String, Codable {
    case unavailable
    case authorizedProvider
}

public enum SystemAccessError: Error, LocalizedError {
    case unavailable
    case denied(String)
    case invalidPath
    case changedSinceInspection
    case verificationFailed
    case backupFailed
    case unsupportedDevice(String)

    public var errorDescription: String? {
        switch self {
        case .unavailable: return "尚未连接可用的授权文件访问提供方。"
        case .denied(let reason): return "访问被拒绝：\(reason)"
        case .invalidPath: return "文件路径无效。"
        case .changedSinceInspection: return "目标文件在检查后发生变化，已停止写入。"
        case .verificationFailed: return "写入后的回读校验失败。"
        case .backupFailed: return "原始文件备份失败，已停止写入。"
        case .unsupportedDevice(let reason): return "当前设备不兼容：\(reason)"
        }
    }
}

/// 由经过授权的运行时提供具体实现。此协议本身不提升权限，也不绕过 iOS 沙盒。
public protocol SystemFileAccessProvider: AnyObject {
    var route: SystemAccessRoute { get }
    func canRead(path: String) -> Bool
    func canWrite(path: String) -> Bool
    func read(path: String, maximumBytes: Int) throws -> Data
    func write(path: String, data: Data) throws
}

/// 默认安全实现：没有接入访问提供方时一律拒绝，不伪报系统权限。
public final class UnavailableSystemAccessProvider: SystemFileAccessProvider {
    public init() {}
    public var route: SystemAccessRoute { .unavailable }
    public func canRead(path: String) -> Bool { false }
    public func canWrite(path: String) -> Bool { false }
    public func read(path: String, maximumBytes: Int) throws -> Data { throw SystemAccessError.unavailable }
    public func write(path: String, data: Data) throws { throw SystemAccessError.unavailable }
}

/// WQ/其他授权运行时的桥接入口。调用方传入已获授权的读写闭包；本模块不包含漏洞利用或提权代码。
public final class AuthorizedRuntimeBridge: SystemFileAccessProvider {
    public typealias PermissionCheck = (_ path: String, _ writing: Bool) -> Bool
    public typealias Reader = (_ path: String, _ maximumBytes: Int) throws -> Data
    public typealias Writer = (_ path: String, _ data: Data) throws -> Void

    private let permissionCheck: PermissionCheck
    private let reader: Reader
    private let writer: Writer

    public init(permissionCheck: @escaping PermissionCheck, reader: @escaping Reader, writer: @escaping Writer) {
        self.permissionCheck = permissionCheck
        self.reader = reader
        self.writer = writer
    }

    public var route: SystemAccessRoute { .authorizedProvider }
    public func canRead(path: String) -> Bool { permissionCheck(path, false) }
    public func canWrite(path: String) -> Bool { permissionCheck(path, true) }

    public func read(path: String, maximumBytes: Int) throws -> Data {
        guard Self.isValid(path) else { throw SystemAccessError.invalidPath }
        guard canRead(path: path) else { throw SystemAccessError.denied("没有读取授权") }
        let data = try reader(path, maximumBytes)
        guard data.count <= maximumBytes else { throw SystemAccessError.denied("文件超过读取大小限制") }
        return data
    }

    public func write(path: String, data: Data) throws {
        guard Self.isValid(path) else { throw SystemAccessError.invalidPath }
        guard canWrite(path: path) else { throw SystemAccessError.denied("没有写入授权") }
        try writer(path, data)
    }

    private static func isValid(_ path: String) -> Bool {
        path.hasPrefix("/") && !path.contains("/../") && !path.hasSuffix("/..") && !path.contains("\0")
    }
}
