import AppKit
import SwiftUI

/// One capability that needs macOS access, what Look does with it, and where it
/// lives in System Settings once it has been answered.
///
/// macOS has no "grant everything" API: each family prompts on its own, from
/// its own call. `Grant all` therefore walks these in order rather than opening
/// one dialog. Automation is absent on purpose - it cannot be requested without
/// actually sending an Apple event, so it stays a first-use prompt.
nonisolated struct PermissionItem: Identifiable {
    enum Capability: String {
        case calendar
        case reminders
        case contacts
    }

    let id: Capability
    let title: String
    /// What Look does with it. Lives in the tooltip rather than the row: the
    /// settings panel is a column of one-line controls, and a paragraph per
    /// permission pushed everything below it off the screen.
    let purpose: String
    /// The System Settings pane that owns it, for when only the user can change
    /// the answer.
    let settingsPane: String

    static let all: [PermissionItem] = [
        PermissionItem(
            id: .calendar,
            title: "日历",
            purpose: "添加、调整日程以及一键加入会议",
            settingsPane: "Privacy_Calendars"),
        PermissionItem(
            id: .reminders,
            title: "提醒事项",
            purpose: "添加、完成和推迟提醒事项",
            settingsPane: "Privacy_Reminders"),
        PermissionItem(
            id: .contacts,
            title: "通讯录",
            purpose: "输入联系人姓名即可发送信息或发起 FaceTime",
            settingsPane: "Privacy_Contacts"),
    ]
}

/// One Settings row holding a chip per capability that needs OS access. Scales
/// by adding chips, not rows: a future connector (Contacts, Photos, ...) is one
/// more entry in `PermissionItem.all`.
struct PermissionsRow: View {
    let themeStore: ThemeStore

    @State private var states: [PermissionItem.Capability: CalendarAccess] = [:]
    @State private var isGranting = false
    /// Shown when a settings deep link fails, so the row never looks inert.
    @State private var problem: String?

    private func state(_ item: PermissionItem) -> CalendarAccess {
        states[item.id, default: .notDetermined]
    }

    /// Capabilities that have never been answered. Only these can still be
    /// prompted: macOS ignores a second request for one already decided.
    private var unanswered: [PermissionItem] {
        PermissionItem.all.filter { state($0) == .notDetermined }
    }

    var body: some View {
        HStack(spacing: 8) {
            Text("系统权限")
                .frame(width: AppConstants.ThemeUI.labelWidth, alignment: .leading)
                .font(themeStore.uiFont(size: CGFloat(themeStore.settings.fontSize - 1), weight: .regular))
                .foregroundStyle(themeStore.secondaryTextColor())

            ForEach(PermissionItem.all) { item in
                PermissionChip(
                    label: item.title,
                    granted: state(item) == .authorized,
                    themeStore: themeStore,
                    help: helpText(item)
                ) {
                    act(on: item)
                }
            }

            // Offered only while something can still be asked, so it is never a
            // button that silently does nothing.
            if !unanswered.isEmpty {
                Button(isGranting ? "请求中…" : "全部授权") { grantAll() }
                    .buttonStyle(.plain)
                    .disabled(isGranting)
                    .font(themeStore.uiFont(size: CGFloat(themeStore.settings.fontSize - 2), weight: .semibold))
                    .foregroundStyle(themeStore.accentColor())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(themeStore.controlFillColor(), in: Capsule())
                    .help("依次请求其余尚未授权的系统权限")
            }

            if let problem {
                Text(problem)
                    .font(themeStore.uiFont(size: CGFloat(themeStore.settings.fontSize - 3), weight: .regular))
                    .foregroundStyle(themeStore.dangerColor())
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .onAppear(perform: refresh)
        // A grant made in System Settings while Look is open should show up on
        // the way back, without a relaunch.
        .onReceive(
            NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
        ) { _ in refresh() }
    }

    /// The chip carries a dot and a name, so the tooltip has to say what this
    /// access is for and what clicking will do - which differs by state.
    private func helpText(_ item: PermissionItem) -> String {
        switch state(item) {
        case .authorized:
            return "\(item.purpose)。已连接 - 如需撤销请前往系统设置。"
        case .writeOnly:
            return "\(item.purpose)。部分权限：请前往系统设置开启读取权限。"
        case .notDetermined:
            return "\(item.purpose)。点击进行授权。"
        case .denied, .restricted:
            return "\(item.purpose)。已拒绝 - 只能在系统设置中重新开启。"
        }
    }

    private func act(on item: PermissionItem) {
        switch state(item) {
        case .notDetermined:
            Task {
                await request(item.id)
                refresh()
            }
        // Answered either way, so only the user can change it, and only there.
        case .authorized, .writeOnly, .denied, .restricted:
            openSettings(pane: item.settingsPane)
        }
    }

    /// Walks the unanswered capabilities in turn. Sequential on purpose: the
    /// prompts are modal one at a time, and firing them together would stack
    /// dialogs the user cannot read.
    private func grantAll() {
        isGranting = true
        Task {
            for item in unanswered {
                await request(item.id)
                refresh()
            }
            isGranting = false
        }
    }

    private func request(_ capability: PermissionItem.Capability) async {
        await PermissionPrompt.run {
            switch capability {
            case .calendar: await EventKitService.shared.requestCalendarAccess()
            case .reminders: await EventKitService.shared.requestReminderAccess()
            case .contacts: await ContactsService.shared.requestAccess()
            }
        }
    }

    private func refresh() {
        states = [
            .calendar: EventKitService.shared.calendarAccess,
            .reminders: EventKitService.shared.reminderAccess,
            .contacts: ContactsService.shared.access,
        ]
    }

    /// Opens a Privacy pane. The modern identifier first - verified on macOS
    /// 26, where `SecurityPrivacyExtension.appex` declares
    /// `com.apple.settings.PrivacySecurity.extension` - with the legacy id as a
    /// fallback for older releases that still answer to it. A silent no-op
    /// would leave a button that looks broken, so a total failure says so.
    private func openSettings(pane: String) {
        let candidates = [
            "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?\(pane)",
            "x-apple.systempreferences:com.apple.preference.security?\(pane)",
        ]
        for candidate in candidates {
            if let url = URL(string: candidate), NSWorkspace.shared.open(url) {
                problem = nil
                return
            }
        }
        problem = "无法打开系统设置：隐私与安全性 > \(pane)。"
    }
}

/// A tappable capsule showing a capability's name and grant state. Green dot
/// when connected; clicking connects it, or opens System Settings once macOS
/// has an answer on file.
struct PermissionChip: View {
    let label: String
    let granted: Bool
    let themeStore: ThemeStore
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Circle()
                    .fill(granted ? Color.green.opacity(0.85) : themeStore.mutedTextColor())
                    .frame(width: 7, height: 7)
                Text(label)
                    .font(themeStore.uiFont(size: CGFloat(themeStore.settings.fontSize - 2), weight: .medium))
                    .foregroundStyle(themeStore.fontColor())
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(themeStore.controlFillColor(), in: Capsule())
        }
        .buttonStyle(.plain)
        .help(help)
    }
}
