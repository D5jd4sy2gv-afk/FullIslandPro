import Foundation

public enum IslandLayoutProfile: String, CaseIterable, Codable, Identifiable {
    case keepCurrent = "保持当前布局"
    case iphone14Pro = "iPhone 14 Pro"
    case iphone14ProMax = "iPhone 14 Pro Max"
    case iphone16Pro = "iPhone 16 Pro"
    case iphone16ProMax = "iPhone 16 Pro Max"
    case iphoneAir = "iPhone Air"
    public var id: String { rawValue }

    public var pixelSize: (width: Int, height: Int)? {
        switch self {
        case .keepCurrent: return nil
        case .iphone14Pro: return (1179, 2556)
        case .iphone14ProMax: return (1290, 2796)
        case .iphone16Pro: return (1206, 2622)
        case .iphone16ProMax: return (1320, 2868)
        case .iphoneAir: return (1260, 2736)
        }
    }
}

public struct IslandLayoutPlan {
    public let profile: IslandLayoutProfile
    public let deviceIdentifier: String
    public let systemVersion: String
    public let targetWidth: Int?
    public let targetHeight: Int?
    public let requiresManualRestart: Bool
}

public enum DeviceCompatibility {
    /// 只做保守的设备族识别；不代表 iOS 已支持该布局，也不代表有系统写入权限。
    public static func supportsProfile(_ profile: IslandLayoutProfile, deviceIdentifier: String, systemVersion: String) -> Bool {
        guard profile != .keepCurrent else { return true }
        let major = Int(systemVersion.split(separator: ".").first ?? "0") ?? 0
        guard major >= 16 else { return false }
        // 目标是 iPhone 14 系列及更早机型；未知设备一律拒绝。
        let allowed = ["iPhone10,", "iPhone11,", "iPhone12,", "iPhone13,", "iPhone14,"]
        return allowed.contains { deviceIdentifier.hasPrefix($0) }
    }
}

public final class IslandLayoutEngine {
    public init() {}

    public func makePlan(profile: IslandLayoutProfile, deviceIdentifier: String, systemVersion: String) throws -> IslandLayoutPlan {
        guard DeviceCompatibility.supportsProfile(profile, deviceIdentifier: deviceIdentifier, systemVersion: systemVersion) else {
            throw SystemAccessError.unsupportedDevice("设备型号或系统版本未通过保守兼容性检查")
        }
        let size = profile.pixelSize
        return IslandLayoutPlan(profile: profile, deviceIdentifier: deviceIdentifier, systemVersion: systemVersion,
                                targetWidth: size?.width, targetHeight: size?.height,
                                requiresManualRestart: profile != .keepCurrent)
    }
}
