import AppKit
import SwiftUI

extension ThemeSettingsView {
    var appearanceTab: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 10) {
                sectionHeader(Self.launcherSection)

                settingRow(Self.themeLabel) {
                    Picker(Self.themeLabel, selection: $settings.uiTheme) {
                        ForEach(BuiltinThemePreset.options(including: settings.uiTheme)) { preset in
                            Text(preset.pickerTitle).tag(preset)
                        }
                    }
                    .settingsMenuPicker()
                    .onChange(of: settings.uiTheme) { _, newValue in
                        themeStore.applyBuiltinTheme(newValue)
                    }
                }

                // Compact has no bar slot and no launchpad, so their rows are split only.
                if themeStore.effectiveLayout == .split {
                    settingRow(Self.barSlotLabel) {
                        Picker(Self.barSlotLabel, selection: $settings.barSlot) {
                            ForEach(BarSlot.allCases) { slot in
                                Text(slot.title).tag(slot)
                            }
                        }
                        .settingsMenuPicker()
                        .help(Self.barSlotHelp)
                    }

                    switch settings.barSlot {
                    case .pinned:
                        pinnedAppsRow
                    case .script:
                        barScriptRow
                    case .running, .todo, .none:
                        EmptyView()
                    }
                }

                switchesRows

                Divider()
                    .overlay(themeStore.dividerColor())
                    .padding(.vertical, 4)

                sectionHeader("布局")

                settingRow("窗口模式", controlWidth: nil) {
                    layoutSegment
                }

                LabeledSlider(
                    title: "卡片间距",
                    value: $settings.innerGap,
                    range: AppConstants.ThemeUI.innerGapRange
                )
                .help(
                    "顶部搜索栏、结果列表与预览面板之间的间距。0 = 一体化平铺；数值越大卡片分离越明显。"
                )

                LabeledSlider(
                    title: "圆角半径",
                    value: $settings.surfaceRadius,
                    range: AppConstants.ThemeUI.surfaceRadiusRange
                )
                .help(
                    "所有界面元素的圆角比例（主面板、顶栏、启动台磁贴与控件）。0 = 直角。"
                )

                sectionHeader("底色与透明度")

                LabeledSlider(title: "红色 (R)", value: $settings.tintRed, range: 0...1)
                LabeledSlider(title: "绿色 (G)", value: $settings.tintGreen, range: 0...1)
                LabeledSlider(title: "蓝色 (B)", value: $settings.tintBlue, range: 0...1)
                LabeledSlider(title: "底色不透明度", value: $settings.tintOpacity, range: 0...1)

                sectionHeader("背景模糊")

                // Disabled rather than hidden, to keep the value visible.
                LabeledSlider(title: "模糊不透明度", value: $settings.blurOpacity, range: 0...1)
                    .disabled(settings.blurMaterial.rendersGlass)
                    .opacity(settings.blurMaterial.rendersGlass ? AppConstants.ThemeUI.disabledControlOpacity : 1)

                LabeledSlider(title: "设置页模糊倍率", value: $settings.settingsBlurMultiplier, range: 0.4...1)
                    .help("打开设置面板时背景模糊减弱的程度。")

                HStack(spacing: 10) {
                    Text("模糊材质")
                        .frame(width: AppConstants.ThemeUI.labelWidth, alignment: .leading)
                        .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 1), weight: .regular))
                        .foregroundStyle(themeStore.secondaryTextColor())

                    Picker("模糊材质", selection: $settings.blurMaterial) {
                        ForEach(LauncherBlurMaterial.options(including: settings.blurMaterial)) { item in
                            Text(item.pickerTitle).tag(item)
                        }
                    }
                    .settingsMenuPicker()

                    Text(settings.blurMaterial.detail)
                        .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 2), weight: .regular))
                        .foregroundStyle(themeStore.mutedTextColor())
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                sectionHeader("字体")

                HStack(spacing: 10) {
                    Text("字体名称")
                        .frame(width: AppConstants.ThemeUI.labelWidth, alignment: .leading)
                        .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 1), weight: .regular))
                        .foregroundStyle(themeStore.secondaryTextColor())

                    TextField("SF Pro Text", text: $settings.fontName)
                        .textFieldStyle(.roundedBorder)
                        .focused($focusedField, equals: .fontName)
                        .onTapGesture {
                            focusedField = .fontName
                            fontSuggestions = themeStore.fontNameSuggestions(for: settings.fontName, limit: 24)
                            showsFontSuggestions = true
                        }
                        .onChange(of: settings.fontName) { _, newValue in
                            if isPickingFontSuggestion {
                                return
                            }
                            fontSuggestions = themeStore.fontNameSuggestions(for: newValue, limit: 24)
                            showsFontSuggestions = focusedField == .fontName
                        }
                        .onSubmit {
                            if let first = fontSuggestions.first {
                                isPickingFontSuggestion = true
                                settings.fontName = first
                                DispatchQueue.main.async {
                                    placeCaretAtEndOfFontField()
                                    isPickingFontSuggestion = false
                                }
                            }
                            showsFontSuggestions = false
                        }
                        .frame(width: 220, alignment: .leading)

                    Text("已安装字体名称")
                        .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 2), weight: .regular))
                        .foregroundStyle(themeStore.mutedTextColor())
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .overlay(alignment: .topLeading) {
                    if showsFontSuggestions && !fontSuggestions.isEmpty {
                        fontSuggestionsDropdown
                            .offset(x: AppConstants.ThemeUI.labelWidth + 10, y: 30)
                    }
                }
                .zIndex(showsFontSuggestions ? 100 : 1)

                LabeledSlider(title: "字号", value: $settings.fontSize, range: 10...28)

                sectionHeader("字体颜色")

                LabeledSlider(title: "文字红 (R)", value: $settings.fontRed, range: 0...1)
                LabeledSlider(title: "文字绿 (G)", value: $settings.fontGreen, range: 0...1)
                LabeledSlider(title: "文字蓝 (B)", value: $settings.fontBlue, range: 0...1)
                LabeledSlider(title: "文字不透明度", value: $settings.fontOpacity, range: 0...1)

                sectionHeader("边框")

                LabeledSlider(title: "边框粗细", value: $settings.borderThickness, range: 0...6)
                LabeledSlider(title: "边框红 (R)", value: $settings.borderRed, range: 0...1)
                LabeledSlider(title: "边框绿 (G)", value: $settings.borderGreen, range: 0...1)
                LabeledSlider(title: "边框蓝 (B)", value: $settings.borderBlue, range: 0...1)
                LabeledSlider(title: "边框不透明度", value: $settings.borderOpacity, range: 0...1)
            }
            .onAppear {
                focusedField = nil
            }
            .onChange(of: focusedField) { _, focused in
                if focused != .fontName {
                    showsFontSuggestions = false
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .lookFocusSettingsInputRequested)) { _ in
                DispatchQueue.main.async {
                    focusedField = .fontName
                    showsFontSuggestions = false
                }
            }
        }
    }

    /// Window layout. The fill is the saved layout; ⌘⇧C can leave the window in
    /// the other one for the rest of the run, and that one takes the ring.
    var layoutSegment: some View {
        let live = themeStore.effectiveLayout
        let itemRadius = max(0, themeStore.controlRadius - 2)
        return HStack(spacing: 2) {
            ForEach(LauncherLayout.allCases) { option in
                let saved = settings.layout == option
                Button {
                    settings.layout = option
                } label: {
                    Text(option.title)
                        .font(
                            themeStore.uiFont(
                                size: CGFloat(settings.fontSize - 1),
                                weight: saved ? .semibold : .regular)
                        )
                        .foregroundStyle(saved ? themeStore.onAccentColor() : themeStore.secondaryTextColor())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 3)
                        .background(
                            saved ? themeStore.accentColor() : Color.clear,
                            in: RoundedRectangle(cornerRadius: itemRadius, style: .continuous)
                        )
                        .overlay {
                            if !saved && live == option {
                                RoundedRectangle(cornerRadius: itemRadius, style: .continuous)
                                    .stroke(themeStore.accentColor(), lineWidth: 1)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .frame(width: AppConstants.ThemeUI.pickerWidth)
        .background(
            themeStore.liftColor(opacity: 0.06),
            in: RoundedRectangle(cornerRadius: themeStore.controlRadius, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: themeStore.controlRadius, style: .continuous)
                .stroke(themeStore.dividerColor(), lineWidth: 1)
        )
        .help(
            "分栏模式在右侧显示预览；紧凑模式仅显示结果列表（窗口更小）。按 ⌘⇧C 可在本次会话临时切换，当前生效布局会带描边提示。"
        )
    }

    private var suggestionCornerRadius: CGFloat {
        themeStore.controlRadius
    }

    var fontSuggestionsDropdown: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(fontSuggestions, id: \.self) { suggestion in
                    Button {
                        isPickingFontSuggestion = true
                        settings.fontName = suggestion
                        fontSuggestions = themeStore.fontNameSuggestions(for: suggestion, limit: 24)
                        showsFontSuggestions = false
                        DispatchQueue.main.async {
                            focusedField = .fontName
                            placeCaretAtEndOfFontField()
                            isPickingFontSuggestion = false
                        }
                    } label: {
                        Text(suggestion)
                            .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 1), weight: .regular))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
        }
        .frame(width: 240, height: 320, alignment: .topLeading)
        .scrollIndicators(.hidden)
        .background(
            themeStore.scrimColor(opacity: 0.72),
            in: RoundedRectangle(cornerRadius: suggestionCornerRadius, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: suggestionCornerRadius, style: .continuous)
                .stroke(themeStore.liftColor(opacity: 0.12), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
    }

    private struct LauncherSwitch {
        let title: String
        let isOn: WritableKeyPath<ThemeSettings, Bool>
        let help: String
    }

    private static let launcherSection = "启动器"
    private static let themeLabel = "主题预设"
    private static let switchGap: CGFloat = 30
    private static let switchLabelGap: CGFloat = 10
    private static let superActionsSwitch = LauncherSwitch(
        title: "超级操作", isOn: \.superActionsEnabled,
        help: "在空输入首页显示快捷控制面板（⌘ + 字母触发）")
    private static let animationsSwitch = LauncherSwitch(
        title: "界面动画", isOn: \.animationsEnabled,
        help: "开启或关闭打开启动器和切换选中项时的动画效果（关闭更省性能）")
    private static let rowDigitsSwitch = LauncherSwitch(
        title: "行号角标", isOn: \.rowDigits,
        help: "在每行结果图标上显示 ⌃1-9 快捷打开编号（关闭后快捷键仍可用）")
    private static let christmasSwitch = LauncherSwitch(
        title: "圣诞装饰", isOn: \.christmasDecorations,
        help:
            "在任意主题上方显示飘雪、氛围光、圣诞树与雪人搜索图标。"
    )

    @ViewBuilder
    private var switchesRows: some View {
        switchesLine(
            themeStore.effectiveLayout == .split
                ? [Self.superActionsSwitch, Self.animationsSwitch] : [Self.animationsSwitch],
            snow: false)
        switchesLine([Self.rowDigitsSwitch, Self.christmasSwitch], snow: true)
    }

    /// The first switch sits in the label column, the rest after it.
    private func switchesLine(_ switches: [LauncherSwitch], snow: Bool) -> some View {
        settingRow(switches.first?.title, controlWidth: nil) {
            HStack(spacing: Self.switchGap) {
                ForEach(switches, id: \.title) { item in
                    if item.title == switches.first?.title {
                        launcherToggle(item)
                    } else {
                        HStack(spacing: Self.switchLabelGap) {
                            settingLabel(item.title)
                                .fixedSize()
                            launcherToggle(item)
                        }
                    }
                }
                if snow, settings.christmasDecorations {
                    Picker("雪量", selection: $settings.christmasSnowAmount) {
                        ForEach(AppConstants.ThemeUI.snowAmounts, id: \.self) { amount in
                            Text("雪量 \(amount.formatted())x").tag(amount)
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                    .fixedSize()
                    .help("调节飘雪密度")
                }
            }
        }
    }

    private func launcherToggle(_ item: LauncherSwitch) -> some View {
        Toggle(item.title, isOn: $settings[dynamicMember: item.isOn])
            .toggleStyle(.switch)
            .labelsHidden()
            .help(item.help)
    }

    func placeCaretAtEndOfFontField() {
        guard let editor = NSApp.keyWindow?.firstResponder as? NSTextView else {
            return
        }
        let location = (editor.string as NSString).length
        editor.setSelectedRange(NSRange(location: location, length: 0))
    }
}

extension View {
    /// A menu picker hugs its title, so it is pinned to the control column's edge.
    fileprivate func settingsMenuPicker() -> some View {
        pickerStyle(.menu)
            .labelsHidden()
            .frame(width: AppConstants.ThemeUI.pickerWidth, alignment: .leading)
    }
}
