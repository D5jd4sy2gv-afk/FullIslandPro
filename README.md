# Full Island Pro — 安全系统配置模块包

本包按现有 FullIslandPro 工程的 Swift 5.9 / iOS 16 最低部署目标制作。将 `Sources/SystemModules/` 中的 Swift 文件加入 XcodeGen 工程的 `Sources` 目录即可编译纳入目标。

## 模块

- `SystemAccessCore.swift`：统一文件访问协议、拒绝默认实现、授权运行时闭包桥接。
- `SystemFileInspector.swift`：读取检查、大小与 SHA-256 摘要。
- `SafeConfigWriter.swift`：写入前摘要冲突检测、原文件备份、备份回读校验、写后回读校验和尽力回滚。
- `RestoreManager.swift`：校验备份摘要后恢复并再次回读验证。
- `IslandLayoutEngine.swift`：布局配置计划与保守设备兼容性检查。

## 接入方式

先在应用组合根创建 `SystemFileAccessProvider`。尚未接入经过授权的运行时前，使用 `UnavailableSystemAccessProvider()`；它会安全拒绝系统文件读写。接入经授权的适配器时，可用 `AuthorizedRuntimeBridge` 把授权提供方的权限检查、读取和写入函数传入。适配器必须返回真实的权限结果，不能硬编码为允许。

示意：

```swift
let provider = AuthorizedRuntimeBridge(
    permissionCheck: { path, writing in
        // 调用你已获授权的文件访问 SDK/API，返回真实结果
        return authorizedPermissionCheck(path, writing)
    },
    reader: { path, limit in authorizedRead(path, limit) },
    writer: { path, data in try authorizedWrite(path, data) }
)
```

上面的 `authorizedPermissionCheck`、`authorizedRead`、`authorizedWrite` 是接入方需要提供的函数，并非本包内置实现。

## 重要边界

本包不包含 iOS 沙盒逃逸、漏洞利用、提权或 SpringBoard 注入代码，也不会自行获得系统目录权限。它实现的是可运行的访问抽象、校验、备份、恢复和布局计划层。要实际写入受保护的系统文件，必须由用户明确授权且合法集成的外部访问提供方完成底层访问；未接入时所有系统写入都会失败关闭。

布局分辨率是候选配置数据，不等于系统已经支持该分辨率或灵动岛行为。写入系统配置前仍需确认准确文件路径、键结构、系统构建兼容性及恢复路径。
