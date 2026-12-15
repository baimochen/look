import Foundation

/// One documented shortcut.
///
/// `id` is the stable handle a binding hangs off: `ShortcutBindingTable` names
/// rows by id, so `keys` is only the default for a row that has one, and both
/// the help screen and Settings show the chord the user is actually on.
struct ShortcutEntry: Identifiable {
    let id: String
    let keys: String
    let action: String
    /// False when there is no chord to reassign - a typed prefix, a positional
    /// `Cmd+N` derived from catalog order, or a pointer affordance. Settings
    /// offers a recorder only where a binding exists, so it never presents a row
    /// that cannot be honoured.
    var remappable: Bool = true

    init(_ id: String, _ keys: String, _ action: String, remappable: Bool = true) {
        self.id = id
        self.keys = keys
        self.action = action
        self.remappable = remappable
    }
}

/// The filter capsules on the help screen. Settings renders every topic in this
/// order, so "all shortcuts" and "the Shortcuts tab" are the same list.
enum ShortcutTopic: String, CaseIterable, Identifiable {
    case main
    case ai
    case prefixes
    case command

    var id: String { rawValue }

    var label: String {
        switch self {
        case .main: return "常规"
        case .ai: return "AI"
        case .prefixes: return "前缀"
        case .command: return "命令"
        }
    }
}

/// Which slice of the catalog a surface is showing. `all` keeps one scroll; the
/// rest narrow it, so arriving from a mode lands on that mode's keys instead of
/// a page the reader has to search.
///
/// Both the help screen (`Cmd+H`) and Settings > Shortcuts filter by this, which
/// is why it sits with the catalog rather than with either screen.
enum ShortcutTopicFilter: CaseIterable, Identifiable {
    case all
    case topic(ShortcutTopic)

    static var allCases: [ShortcutTopicFilter] { [.all] + ShortcutTopic.allCases.map(Self.topic) }

    static let ai = ShortcutTopicFilter.topic(.ai)

    var id: String {
        switch self {
        case .all: return "all"
        case .topic(let topic): return topic.id
        }
    }

    var label: String {
        switch self {
        case .all: return "全部"
        case .topic(let topic): return topic.label
        }
    }

    var groups: [ShortcutGroup] {
        switch self {
        case .all: return ShortcutCatalog.groups
        case .topic(let topic): return ShortcutCatalog.groups(for: topic)
        }
    }
}

extension ShortcutTopicFilter: Equatable {
    static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }
}

/// One titled block. The title is the identity: two groups never share one.
struct ShortcutGroup: Identifiable {
    let title: String
    let topic: ShortcutTopic
    let entries: [ShortcutEntry]
    var id: String { title }
}

/// The single source of truth for keyboard documentation. Every row carrying a
/// `ShortcutBindingTable` entry is rebindable in Settings > Shortcuts, where the
/// `keys` below are what Reset goes back to.
///
/// Both surfaces read this: the in-window help screen (`Cmd+H`, filtered by
/// topic) and Settings > Shortcuts (flat, every group). They used to be two
/// hand-maintained tables, which drifted - six rows were duplicated verbatim,
/// the AI keys existed only in help, and the `Cmd+N` command list in Settings
/// had gone stale enough to name the wrong command.
enum ShortcutCatalog {
    static let groups: [ShortcutGroup] = [
        ShortcutGroup(
            title: "全局", topic: .main,
            entries: [
                ShortcutEntry("global.toggleLauncher", "Cmd+Space", "在任意应用中显示或隐藏 Look"),
                ShortcutEntry(
                    "global.quit", "Cmd+Option+Q", "彻底退出 Look（Cmd+Q 仅隐藏窗口）", remappable: false),
            ]),

        ShortcutGroup(
            title: "主界面", topic: .main,
            entries: [
                ShortcutEntry("main.open", "Enter", "打开所选应用/文件/文件夹，或复制所选剪贴板内容"),
                ShortcutEntry("main.copy", "Cmd+C", "复制所选文件/文件夹到剪贴板"),
                ShortcutEntry("main.pick", "Cmd+P", "选中/取消选中当前文件或文件夹（多选复制）"),
                ShortcutEntry("main.openPicked", "Shift+Enter", "一次性打开所有已选项目"),
                ShortcutEntry("main.clearPicks", "Cmd+Shift+P", "清空所有已选项目"),
                ShortcutEntry(
                    "main.trash", "Cmd+D",
                    "将所选文件/文件夹移至废纸篓（选中废纸篓时为清空）或删除剪贴板记录"),
                ShortcutEntry(
                    "main.actions", "Cmd+K / Ctrl+K",
                    "打开当前行的操作菜单（Cmd+J/K 或 Ctrl+J/K 移动，Enter 执行）"),
                ShortcutEntry(
                    "main.quickActionToggle", "Cmd+O",
                    "切换所选项目的开关状态（蓝牙、Wi-Fi、勿扰等）"),
                ShortcutEntry("main.moveTab", "Tab / Shift+Tab", "切换选中项"),
                ShortcutEntry("main.moveArrows", "Up / Down", "上下移动选中项"),
                ShortcutEntry(
                    "main.openByDigit", "Ctrl+1..9", "直接打开图标上显示对应数字的结果行"),
                ShortcutEntry(
                    "apps.focusByDigit", "Cmd+1..9", "切换到搜索栏右侧显示对应数字的应用"),
                ShortcutEntry("main.reveal", "Cmd+F", "在访达中显示所选应用/文件/文件夹"),
                ShortcutEntry(
                    "main.edit", "Cmd+E", "用编辑器打开所选文件/文件夹（需配置 text_editor / code_editor）"),
                ShortcutEntry(
                    "main.terminal", "Cmd+T",
                    "在该目录打开终端（需配置 terminal）；未选中行时切换主题"),
                ShortcutEntry("main.webSearch", "Cmd+Enter", "在网页中搜索当前关键词"),
                ShortcutEntry("main.commandMode", "Cmd+/", "进入命令模式"),
                ShortcutEntry(
                    "main.commandJump", ":cmd", "在首页直接跳转命令（如 :calc 2+2、:kill chrome）",
                    remappable: false),
                ShortcutEntry("main.hideApp", "Cmd+Shift+H", "在 Look 中隐藏所选应用"),
                ShortcutEntry("main.help", "Cmd+H", "打开或关闭此帮助页面"),
                ShortcutEntry("main.back", "Esc", "返回上一级或关闭面板"),
                ShortcutEntry("main.hideLauncher", "Shift+Esc", "隐藏启动器"),
            ]),

        // The strip on the empty home screen. Keys are the tile mnemonics from
        // the shared catalog (core/qactions), fired with Cmd.
        ShortcutGroup(
            title: "超级操作面板", topic: .main,
            entries: [
                ShortcutEntry("super.bluetoothWifi", "Cmd+B / Cmd+W", "开关蓝牙 / Wi-Fi"),
                ShortcutEntry(
                    "super.themeAwake", "Cmd+T / Cmd+K",
                    "切换深浅主题 / 开关防休眠（仅空输入时有效；选中行时 Cmd+T 打开终端）"
                ),
                ShortcutEntry("super.screensaverMic", "Cmd+S / Cmd+M", "启动屏保 / 麦克风静音切换"),
                ShortcutEntry("super.playPause", "Cmd+P", "播放 / 暂停当前媒体"),
                ShortcutEntry("super.power", "Cmd+R / Cmd+D", "重启 / 关机（连按两次确认，Esc 取消）"),
                ShortcutEntry(
                    "super.toggleStrip", "设置 > 外观", "显示或隐藏超级操作面板",
                    remappable: false),
            ]),

        ShortcutGroup(
            title: "剪贴板历史", topic: .main,
            entries: [
                ShortcutEntry("clipboard.copyBack", "Enter", "将所选历史记录复制回剪贴板"),
                ShortcutEntry(
                    "clipboard.paste", "Cmd+I",
                    "将所选历史记录直接粘贴到原应用（文本/图片）；选中文件或已多选时粘贴文件"
                ),
                ShortcutEntry("clipboard.remove", "Cmd+D", "从 Look 历史记录中移除所选条目"),
            ]),

        ShortcutGroup(
            title: "视图与面板", topic: .main,
            entries: [
                ShortcutEntry("view.settings", "Cmd+, / Cmd+Shift+,", "打开或关闭设置面板"),
                ShortcutEntry("view.reloadConfig", "Cmd+Shift+;", "重新加载 ~/.look/config"),
                ShortcutEntry(
                    "view.toggleLayout", "Cmd+Shift+C",
                    "临时在分栏与紧凑布局间切换（退出前有效，不修改配置）"),
                ShortcutEntry("view.zoomOut", "Cmd+-", "缩小界面比例"),
                ShortcutEntry("view.zoomIn", "Cmd+=", "放大界面比例"),
                ShortcutEntry(
                    "view.zoomReset", "Cmd+0", "重置界面缩放（在 AI 列表中为打开第 10 条对话）"),
            ]),

        // The `>` assistant: the sessions list, a live conversation, and the keys
        // that only exist there (the running-apps strip is hidden in this mode,
        // so Cmd+digit addresses conversations instead of apps).
        ShortcutGroup(
            title: "AI 模式 (>)", topic: .ai,
            entries: [
                ShortcutEntry(
                    "ai.enter", ">", "进入 AI 模式（首页无搜索结果时直接按 Enter 也可进入）",
                    remappable: false),
                ShortcutEntry("ai.send", "Enter", "发送消息，或打开高亮的对话"),
                ShortcutEntry("ai.newline", "Shift+Enter", "输入框换行（最多自动展开至 6 行）"),
                ShortcutEntry(
                    "ai.historyOlder", "Option+Up", "向上翻阅历史提问（类似终端历史）"),
                ShortcutEntry("ai.historyNewer", "Option+Down", "向下翻阅历史提问"),
                ShortcutEntry("ai.selectText", "Shift+Up / Shift+Down", "在正在编辑的消息中选中文本"),
                ShortcutEntry(
                    "ai.openSession", "Cmd+1..Cmd+9, Cmd+0",
                    "打开对应编号的对话（Cmd+0 为第 10 条）"),
                ShortcutEntry("ai.moveList", "Tab / Up / Down", "在对话列表中上下移动"),
                ShortcutEntry("ai.deleteSession", "Cmd+D", "删除高亮的对话"),
                ShortcutEntry("ai.undo", "Cmd+Z", "撤销上一次操作，或恢复刚删除的对话"),
                ShortcutEntry("ai.stop", "Cmd+.", "停止当前正在生成的回答"),
                ShortcutEntry(
                    "ai.mention", "@name", "在消息中引用文件（Enter 选中高亮文件）",
                    remappable: false),
                ShortcutEntry("ai.exactTime", "@ 5pm", "为日程或提醒事项指定具体时间", remappable: false),
                ShortcutEntry(
                    "ai.chooseNumbered", "1, 2, 3 + Enter", "回答“选择哪一项”的编号列表",
                    remappable: false),
                ShortcutEntry("ai.help", "Cmd+H", "不离开对话直接打开帮助面板"),
                ShortcutEntry("ai.escape", "Esc", "先关闭文件浮窗，再退出当前对话"),
                ShortcutEntry("ai.leave", "Shift+Esc", "直接退出 AI 模式回到首页"),
            ]),

        ShortcutGroup(title: "查询前缀", topic: .prefixes, entries: prefixEntries),

        ShortcutGroup(
            title: "命令模式", topic: .command,
            entries: [commandSwitchEntry] + [
                ShortcutEntry("command.switchTab", "Tab / Shift+Tab", "切换命令"),
                ShortcutEntry("command.byPort", "3000", "按端口号或 PID 查找进程", remappable: false),
                ShortcutEntry("command.killSelect", "Up / Down", "在进程结果中选择应用"),
                ShortcutEntry("command.killConfirm", "Y / N", "确认 / 取消结束进程操作"),
                ShortcutEntry("command.back", "Esc", "返回应用列表"),
            ]),

        ShortcutGroup(
            title: "番茄钟 (/pomo)", topic: .command,
            entries: [
                ShortcutEntry("pomo.startPause", "Space", "开始 / 暂停当前计时"),
                ShortcutEntry("pomo.reset", "R", "重置计时器回到初始状态"),
                ShortcutEntry("pomo.music", "P", "播放 / 暂停背景音乐"),
                ShortcutEntry(
                    "pomo.standby", "无操作 5 秒",
                    "闲置 5 秒后自动淡入极简时钟待机界面，任意输入恢复", remappable: false),
                ShortcutEntry(
                    "pomo.menuBar", "菜单栏图标", "点击顶部菜单栏计时图标可快速回到 /pomo",
                    remappable: false),
            ]),

        ShortcutGroup(
            title: "待办与测速 (/todo & /speed)", topic: .command,
            entries: [
                ShortcutEntry("todo.togglePage", "Cmd+N", "在 /todo 中切换「任务 / 统计」页面"),
                ShortcutEntry("todo.save", "Cmd+S", "在 /todo 中保存更改"),
                ShortcutEntry("todo.undo", "Cmd+Z", "在 /todo 中撤销上一步任务修改"),
                ShortcutEntry("todo.redo", "Cmd+Shift+Z", "在 /todo 中重做已撤销的修改"),
                ShortcutEntry("speed.rerun", "R", "在 /speed 中重新测速"),
                ShortcutEntry("speed.revealAddress", "E", "在 /speed 中显示或隐藏公网 IP 地址"),
            ]),
    ]

    /// Groups for one topic, in reading order.
    static func groups(for topic: ShortcutTopic) -> [ShortcutGroup] {
        groups.filter { $0.topic == topic }
    }

    static var allEntries: [ShortcutEntry] { groups.flatMap(\.entries) }

    static func entry(_ id: String) -> ShortcutEntry? {
        allEntries.first { $0.id == id }
    }

    /// Derived from the canonical prefix list so the help screen, the Shortcuts
    /// tab, and the `"` discovery menu cannot drift.
    private static var prefixEntries: [ShortcutEntry] {
        AppConstants.Launcher.PrefixSuggestion.all.map { entry in
            ShortcutEntry("prefix.\(entry.prefix)", entry.displayWithArg, entry.description, remappable: false)
        }
    }

    /// Derived from `commandCatalog`, whose ORDER is the mapping: ⌘N selects the
    /// Nth entry. Writing this list by hand is what let Settings claim ⌘4 was
    /// `/kill` after `/speed` was inserted ahead of it. Not remappable for the
    /// same reason - the binding is positional, so reordering the catalog is the
    /// only way to change it.
    private static var commandSwitchEntry: ShortcutEntry {
        let commands = AppConstants.Launcher.commandCatalog
        let names = commands.map { "/\($0.id)" }.joined(separator: ", ")
        let keys = commands.isEmpty ? "Cmd+1" : "Cmd+1..\(commands.count)"
        return ShortcutEntry("command.switchByIndex", keys, "直接切换到 \(names)", remappable: false)
    }
}
