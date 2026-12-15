import Foundation

/// Swift mirror of the shared `look_qactions` descriptor (see
/// `docs/writing-controls.md`). Decoded from the FFI JSON with
/// `.convertFromSnakeCase`, so `action_id` -> `actionId`, `on_label` ->
/// `onLabel`, etc. This is the declarative half; execution is a `SystemControl`
/// adapter resolved by `actionId` in `ActionAdapterRegistry`.

/// How the action's control renders in the panel.
enum QuickActionControlKind: String, Decodable {
    case toggle
    case button
}

/// A read-only field shown above the actions. `valueKey` is resolved to a live
/// value by the native adapter (the descriptor only declares the label + key).
struct QuickActionInfoField: Decodable, Equatable {
    let label: String
    let valueKey: String
}

/// A declared Quick Action for a result.
struct QuickActionDescriptor: Decodable, Equatable, Identifiable {
    let actionId: String
    let title: String
    let control: QuickActionControlKind
    let onLabel: String?
    let offLabel: String?
    let info: [QuickActionInfoField]
    /// A question to ask before running, already expanded against the row.
    ///
    /// Carried ON the descriptor rather than looked up when the key is pressed:
    /// a lookup can miss (a cleared cache, a load still in flight) and a missing
    /// question reads as "no confirmation needed", which would run a destructive
    /// action silently. The descriptor is what gets activated, so the guard
    /// travels with it.
    var confirm: String? = nil
    /// Chord that already runs this, shown right-aligned in the menu.
    var shortcut: String? = nil

    var id: String { actionId }
}

/// Maps platform-neutral Quick Action / Launchpad strings from `core/qactions`
/// into Simplified Chinese for the macOS shell without breaking core Rust tests.
enum QuickActionLocalization {
    static func title(for actionId: String, fallback: String) -> String {
        switch actionId {
        case "bluetooth": return "蓝牙"
        case "wifi": return "Wi-Fi"
        case "theme": return "主题"
        case "keepawake": return "防休眠"
        case "screensaver": return "屏保"
        case "mic": return "麦克风"
        case "restart": return "重启"
        case "shutdown": return "关机"
        case "battery": return "电池"
        case "weather": return "天气"
        default: return fallback
        }
    }

    /// Launchpad tile title keeping the mnemonic character so `mnemonicText` can
    /// still highlight the `⌘<key>` shortcut letter.
    static func tileTitle(for actionId: String, mnemonic: Character?, fallback: String) -> String {
        let base = title(for: actionId, fallback: fallback)
        guard let mnemonic else { return base }
        if base.range(of: String(mnemonic), options: [.caseInsensitive]) != nil {
            return base
        }
        return "\(base) (\(mnemonic))"
    }

    static func stateLabel(_ raw: String?) -> String? {
        guard let raw else { return nil }
        switch raw.lowercased() {
        case "on": return "已开启"
        case "off": return "已关闭"
        case "dark": return "深色"
        case "light": return "浅色"
        case "muted": return "已静音"
        case "status": return "状态"
        default: return raw
        }
    }

    static func confirmPrompt(for actionId: String, fallback: String?) -> String {
        switch actionId {
        case "restart": return "确认重启？"
        case "shutdown": return "确认关机？"
        default: return fallback ?? "确认执行？"
        }
    }
}
