import AppKit
import SwiftUI
import UniformTypeIdentifiers

extension ThemeSettingsView {
    var backgroundTab: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollViewReader { proxy in
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 10) {
                        AISettingsSection(settings: $settings)

                        settingRow("搜索引擎") {
                            Picker("搜索引擎", selection: webSearchChoice) {
                                ForEach(WebSearchChoice.allCases) { choice in
                                    Text(choice.title).tag(choice)
                                }
                            }
                            .pickerStyle(.menu)
                            .labelsHidden()
                        }

                        if webSearchChoice.wrappedValue == .custom {
                            let refused = webSearchURLRefused
                            settingRow(nil, controlWidth: Self.webSearchURLWidth) {
                                TextField(Self.webSearchURLExample, text: $webSearchURLInput)
                                    .textFieldStyle(.roundedBorder)
                                    .foregroundStyle(refused ? themeStore.dangerColor() : Color.primary)
                                    .focused($focusedField, equals: .webSearchURL)
                                    .onSubmit { applyWebSearchURLInput() }
                            } trailing: {
                                Text(Self.webSearchURLHint)
                                    .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 2), weight: .regular))
                                    .foregroundStyle(refused ? themeStore.dangerColor() : themeStore.mutedTextColor())
                            }
                        }

                        Divider()
                            .overlay(themeStore.dividerColor())
                            .padding(.vertical, 4)

                        Text("背景图片")
                            .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 1), weight: .semibold))
                            .foregroundStyle(themeStore.secondaryTextColor())

                        settingRow("图片") {
                            Button("选择图片") { selectBackgroundImage() }
                        } trailing: {
                            Text(settings.backgroundImagePath ?? "未选择图片")
                                .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 2), weight: .regular))
                                .foregroundStyle(themeStore.mutedTextColor())
                                .lineLimit(1)
                                .truncationMode(.middle)

                            if settings.backgroundImagePath != nil {
                                Button("清除") {
                                    withAnimation(Motion.Fade.animation) {
                                        themeStore.setBackgroundImage(url: nil)
                                    }
                                }
                            }
                        }

                        settingRow("填充方式", hint: settings.backgroundImageMode.detail) {
                            Picker("填充方式", selection: $settings.backgroundImageMode) {
                                ForEach(BackgroundImageMode.allCases) { mode in
                                    Text(mode.title).tag(mode)
                                }
                            }
                            .pickerStyle(.menu)
                            .labelsHidden()
                        }

                        LabeledSlider(title: "图片不透明度", value: $settings.backgroundImageOpacity, range: 0...1)
                        LabeledSlider(title: "图片模糊度", value: $settings.backgroundImageBlur, range: 0...30)

                        Divider()
                            .overlay(themeStore.dividerColor())
                            .padding(.vertical, 4)

                        Text("文件索引")
                            .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 1), weight: .semibold))
                            .foregroundStyle(themeStore.secondaryTextColor())

                        settingRow("扫描深度", hint: "索引遍历的目录层级深度") {
                            TextField("4", text: $fileScanDepthInput)
                                .textFieldStyle(.roundedBorder)
                                .onChange(of: fileScanDepthInput) { _, value in
                                    fileScanDepthInput = sanitizedNumericInput(value)
                                    if let parsed = Int(fileScanDepthInput) {
                                        if parsed >= AppConstants.FileScan.minDepth
                                            && parsed <= AppConstants.FileScan.maxDepth
                                        {
                                            settings.fileScanDepth = parsed
                                            fileScanDepthError = nil
                                        } else {
                                            fileScanDepthError =
                                                "范围需在 \(AppConstants.FileScan.minDepth)-\(AppConstants.FileScan.maxDepth) 之间"
                                        }
                                    }
                                }
                                .help("有效范围：\(AppConstants.FileScan.minDepth)-\(AppConstants.FileScan.maxDepth)")
                        } trailing: {
                            if let error = fileScanDepthError {
                                Text(error)
                                    .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 2), weight: .regular))
                                    .foregroundStyle(themeStore.dangerColor())
                            }
                        }

                        settingRow("扫描数量上限", hint: "每次刷新最多索引的文件数量") {
                            TextField(String(AppConstants.FileScan.defaultLimit), text: $fileScanLimitInput)
                                .textFieldStyle(.roundedBorder)
                                .onChange(of: fileScanLimitInput) { _, value in
                                    fileScanLimitInput = sanitizedNumericInput(value)
                                    if let parsed = Int(fileScanLimitInput) {
                                        if parsed >= AppConstants.FileScan.minLimit
                                            && parsed <= AppConstants.FileScan.maxLimit
                                        {
                                            settings.fileScanLimit = parsed
                                            fileScanLimitError = nil
                                        } else {
                                            fileScanLimitError =
                                                "范围需在 \(AppConstants.FileScan.minLimit)-\(AppConstants.FileScan.maxLimit) 之间"
                                        }
                                    }
                                }
                        } trailing: {
                            if let error = fileScanLimitError {
                                Text(error)
                                    .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 2), weight: .regular))
                                    .foregroundStyle(themeStore.dangerColor())
                            }
                        }

                        settingRow(
                            "延迟索引",
                            hint: "当文件或应用变动时，打开启动器自动刷新索引"
                        ) {
                            Toggle("", isOn: $settings.lazyIndexingEnabled).labelsHidden()
                        }

                        settingRow("额外扫描目录", alignment: .top) {
                            Button("添加目录") {
                                selectExtraScanDirectory()
                            }
                        } trailing: {
                            VStack(alignment: .leading, spacing: 8) {
                                if themeStore.extraFileScanRoots.isEmpty {
                                    Text("暂无额外扫描目录")
                                        .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 2), weight: .regular))
                                        .foregroundStyle(themeStore.mutedTextColor())
                                } else {
                                    ScrollView(.horizontal) {
                                        HStack(spacing: 8) {
                                            ForEach(themeStore.extraFileScanRoots, id: \.self) { path in
                                                RemovablePill(themeStore: themeStore, removeLabel: "移除 \(path)") {
                                                    themeStore.removeExtraFileScanRoot(path)
                                                    extraScanDirectoryMessage = nil
                                                } label: {
                                                    Text(path).lineLimit(1)
                                                }
                                            }
                                        }
                                    }
                                    .scrollIndicators(.hidden)
                                }

                                if let extraScanDirectoryMessage {
                                    Text(extraScanDirectoryMessage)
                                        .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 2), weight: .regular))
                                        .foregroundStyle(themeStore.dangerColor())
                                }

                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        settingRow("忽略文件夹", alignment: .top) {
                            Button("添加文件夹") {
                                selectExcludedFolderPath()
                            }
                        } trailing: {
                            VStack(alignment: .leading, spacing: 8) {
                                if themeStore.excludedFolderPaths.isEmpty {
                                    Text("暂无忽略的文件夹路径")
                                        .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 2), weight: .regular))
                                        .foregroundStyle(themeStore.mutedTextColor())
                                } else {
                                    ScrollView(.horizontal) {
                                        HStack(spacing: 8) {
                                            ForEach(themeStore.excludedFolderPaths, id: \.self) { path in
                                                RemovablePill(themeStore: themeStore, removeLabel: "移除 \(path)") {
                                                    themeStore.removeExcludedFolderPath(path)
                                                } label: {
                                                    Text(path).lineLimit(1)
                                                }
                                            }
                                        }
                                    }
                                    .scrollIndicators(.hidden)
                                }

                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        Divider()
                            .overlay(themeStore.dividerColor())
                            .padding(.vertical, 4)

                        Text("隐私与日志")
                            .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 1), weight: .semibold))
                            .foregroundStyle(themeStore.secondaryTextColor())

                        settingRow(
                            "后端日志级别",
                            hint: "默认仅记录错误；排查问题时可改为 Info 或 Debug"
                        ) {
                            Picker("后端日志级别", selection: $settings.backendLogLevel) {
                                ForEach(BackendLogLevel.allCases) { level in
                                    Text(level.title).tag(level)
                                }
                            }
                            .pickerStyle(.menu)
                            .labelsHidden()
                        }

                        Divider()
                            .overlay(themeStore.dividerColor())
                            .padding(.vertical, 4)

                        Text("启动")
                            .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 1), weight: .semibold))
                            .foregroundStyle(themeStore.secondaryTextColor())

                        settingRow("开机自启动", hint: "登录 macOS 时自动在后台启动 Look") {
                            Toggle("", isOn: $settings.launchAtLogin).labelsHidden()
                        }

                        Divider()
                            .overlay(themeStore.dividerColor())
                            .padding(.vertical, 4)

                        Text("配置文件")
                            .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 1), weight: .semibold))
                            .foregroundStyle(themeStore.secondaryTextColor())

                        settingRow(
                            nil,
                            hint: "重新生成默认配置文件（将覆盖当前配置）。"
                        ) {
                            Button("重建默认配置") {
                                showFreshConfigConfirm = true
                                freshConfigMessage = nil
                            }
                        } trailing: {
                            if let freshConfigMessage {
                                Text(freshConfigMessage)
                                    .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 2), weight: .regular))
                                    .foregroundStyle(themeStore.mutedTextColor())
                            }
                        }

                        Divider()
                            .overlay(themeStore.dividerColor())
                            .padding(.vertical, 4)

                        aboutSection
                            .id(Self.aboutAnchorID)

                    }
                    .background {
                        Color.clear
                            .contentShape(Rectangle())
                            .onTapGesture { focusedField = nil }
                    }
                }
                .onAppear {
                    syncIndexingInputsFromSettings()
                    syncWebSearchInputFromSettings()
                }
                .onChange(of: focusedField) { previous, _ in
                    if previous == .webSearchURL {
                        applyWebSearchURLInput()
                    }
                }
                .onChange(of: settings.fileScanDepth) { _, _ in
                    fileScanDepthInput = String(settings.fileScanDepth)
                }
                .onChange(of: settings.fileScanLimit) { _, _ in
                    fileScanLimitInput = String(settings.fileScanLimit)
                }
                // Reveal the About/update result after a manual "Check for Updates".
                .onChange(of: updateChecker.statusMessage) { _, message in
                    guard message != nil else { return }
                    withAnimation {
                        proxy.scrollTo(Self.aboutAnchorID, anchor: .bottom)
                    }
                }
            }
        }
    }

    static let aboutAnchorID = "look-about-section"

    /// One view: `.id` on a builder pair tags both, and the scroll landed on
    /// the heading.
    var aboutSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("关于")
                .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 1), weight: .semibold))
                .foregroundStyle(themeStore.secondaryTextColor())

            AppUpdateStatusView(themeStore: themeStore)
        }
    }

    func selectBackgroundImage() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.image]
        if FilePanel.runModal(panel) == .OK {
            withAnimation(Motion.Fade.animation) {
                themeStore.setBackgroundImage(url: panel.url)
            }
        }
    }

    func selectExcludedFolderPath() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        if FilePanel.runModal(panel) == .OK, let url = panel.url {
            withAnimation(Motion.Insert.animation) {
                themeStore.addExcludedFolderPath(url: url)
            }
        }
    }

    func selectExtraScanDirectory() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        if FilePanel.runModal(panel) == .OK, let url = panel.url {
            withAnimation(Motion.Insert.animation) {
                if let error = themeStore.addExtraFileScanRoot(url: url) {
                    extraScanDirectoryMessage = error.message
                } else {
                    extraScanDirectoryMessage = nil
                }
            }
        }
    }

    func syncIndexingInputsFromSettings() {
        fileScanDepthInput = String(settings.fileScanDepth)
        fileScanLimitInput = String(settings.fileScanLimit)
    }

    static let webSearchURLWidth: CGFloat = 320
    static let webSearchURLExample = "https://search.brave.com/search?q=%s"
    static let webSearchURLHint = "%s 代表搜索关键词"

    /// Custom while the saved value is a URL template, or once it is picked
    /// and the URL is still to be typed.
    var webSearchChoice: Binding<WebSearchChoice> {
        Binding(
            get: { webSearchCustomPicked ? .custom : WebSearchChoice(configValue: settings.webSearchEngine) },
            set: { choice in
                webSearchCustomPicked = choice == .custom
                if choice != .custom {
                    webSearchURLInput = ""
                    settings.webSearchEngine = choice.rawValue
                }
            }
        )
    }

    func syncWebSearchInputFromSettings() {
        let isCustom = WebSearchChoice(configValue: settings.webSearchEngine) == .custom
        webSearchURLInput = isCustom ? settings.webSearchEngine : ""
        webSearchCustomPicked = false
    }

    var trimmedWebSearchURLInput: String {
        webSearchURLInput.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Whether the core refuses the typed URL.
    var webSearchURLRefused: Bool {
        let url = trimmedWebSearchURLInput
        return !url.isEmpty && !EngineBridge.shared.isValidWebSearch(url)
    }

    /// On Enter, Save, or leaving the box: a refused or empty URL falls back
    /// to the engine in effect, picker included.
    func applyWebSearchURLInput() {
        let url = trimmedWebSearchURLInput
        guard !url.isEmpty, !webSearchURLRefused else {
            syncWebSearchInputFromSettings()
            return
        }
        settings.webSearchEngine = url
    }

    func sanitizedNumericInput(_ value: String) -> String {
        String(value.filter(\.isNumber))
    }

    func applyFileScanDepthInput() {
        guard let parsed = Int(fileScanDepthInput), parsed > 0 else {
            fileScanDepthInput = String(settings.fileScanDepth)
            return
        }
        settings.fileScanDepth = min(max(1, parsed), 12)
        fileScanDepthInput = String(settings.fileScanDepth)
    }

    func applyFileScanLimitInput() {
        guard let parsed = Int(fileScanLimitInput), parsed > 0 else {
            fileScanLimitInput = String(settings.fileScanLimit)
            return
        }
        settings.fileScanLimit = min(max(500, parsed), 50_000)
        fileScanLimitInput = String(settings.fileScanLimit)
    }

    func runFreshConfigReset() {
        let ok = themeStore.regenerateFreshConfigFile()
        syncIndexingInputsFromSettings()
        freshConfigMessage = ok ? "已重建默认配置" : "重建配置失败"
        if ok {
            NotificationCenter.default.post(name: .lookReloadConfigRequested, object: nil)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            freshConfigMessage = nil
        }
        NotificationCenter.default.post(name: .lookFocusSettingsInputRequested, object: nil)
    }

    var hasIndexingError: Bool {
        fileScanDepthError != nil || fileScanLimitError != nil
    }
}
