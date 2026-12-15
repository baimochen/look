import SwiftUI

extension ThemeSettingsView {
    static let barSlotLabel = "搜索栏右侧"
    static let barSlotHelp =
        "搜索栏右侧显示的内容。运行中或固定的应用可通过 ⌘1-9 快速切换。"
    private static let pinnedLabel = "固定的应用"
    private static let pinnedEmpty = "可在应用行的操作菜单（⌘K）中固定应用"
    private static let pinnedMissing = "缺失"
    private static let unpinFailed = "取消固定失败"
    private static let unpinFailedDuration = 1.6
    private static let pinGap: CGFloat = 8
    private static let barScriptLabel = "搜索栏脚本"
    private static let barScriptUnset =
        "请在 ~/.look/config 中将 bar_script 设为命令或脚本路径，然后重载配置"
    private static let barScriptPending = "打开启动器时运行"
    private static let barScriptSilent = "无输出内容"
    private static let barScriptCommandMaxWidth: CGFloat = 320

    var pinnedAppsRow: some View {
        settingRow(Self.pinnedLabel, controlWidth: nil) {
            if barSlotService.pins.isEmpty {
                settingHint(Self.pinnedEmpty)
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: Self.pinGap) {
                        ForEach(barSlotService.pins) { pin in
                            RemovablePill(themeStore: themeStore, removeLabel: "Unpin \(pin.title ?? pin.id)") {
                                unpin(pin)
                            } label: {
                                pinLabel(pin)
                            }
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    var barScriptRow: some View {
        let command = themeStore.barScript
        return settingRow(Self.barScriptLabel, controlWidth: nil) {
            if command.isEmpty {
                settingHint(Self.barScriptUnset)
            } else {
                HStack(spacing: 10) {
                    Text(command)
                        .font(.system(size: CGFloat(settings.fontSize - 2), design: .monospaced))
                        .foregroundStyle(themeStore.secondaryTextColor())
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .frame(maxWidth: Self.barScriptCommandMaxWidth, alignment: .leading)
                        .layoutPriority(1)
                        .help(command)

                    scriptStatus(for: command)
                }
            }
        }
    }

    private func pinLabel(_ pin: BarPin) -> some View {
        HStack(spacing: 0) {
            Text(pin.title ?? pin.id)
            if pin.title == nil {
                Text(" (\(Self.pinnedMissing))")
                    .foregroundStyle(themeStore.mutedTextColor())
            }
        }
        .lineLimit(1)
    }

    private func unpin(_ pin: BarPin) {
        guard themeStore.togglePinnedApp(pin.id) == nil else { return }
        saveMessage = SaveMessage(text: Self.unpinFailed, succeeded: false)
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.unpinFailedDuration) {
            saveMessage = nil
        }
    }

    private func scriptStatus(for command: String) -> some View {
        let outcome = barSlotService.scriptOutcome(for: command)
        let text =
            outcome?.error ?? barSlotService.scriptLine(for: command)
            ?? (outcome == nil ? Self.barScriptPending : Self.barScriptSilent)
        return settingHint(text, color: outcome?.error == nil ? nil : themeStore.dangerColor())
            .truncationMode(.tail)
            .textSelection(.enabled)
            .help(text)
    }
}
