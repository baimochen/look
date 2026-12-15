import SwiftUI

/// The AI block of Advanced settings, extracted into its own `View` so the giant
/// `backgroundTab` body stays small. (A single over-large @ViewBuilder body could
/// miscompile into an AttributeGraph crash when the settings scroll view updates.)
struct AISettingsSection: View {
    @EnvironmentObject var themeStore: ThemeStore
    @Binding var settings: ThemeSettings

    private var availability: AIProviderAvailability {
        AIQueryRouter.shared.availability(of: settings.aiProvider)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            headerRow
            providerRow

            if settings.aiProvider == .ollama {
                ollamaRow
            }

            // Only worth a row when the configured provider is off-machine;
            // with a local model there is nothing to decide.
            if settings.aiEnabled,
                !AIQueryRouter.shared.allowsPrivateContext(settings.aiProvider)
                    || settings.aiAllowRemoteContext
            {
                remoteContextRow
            }

            PermissionsRow(themeStore: themeStore)
        }
    }

    private var headerRow: some View {
        HStack(spacing: 10) {
            Text("AI")
                .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 1), weight: .semibold))
                .foregroundStyle(themeStore.secondaryTextColor())

            // Not gated on provider availability - the web answer card and search
            // suggestions work without it; the model tier self-skips when off.
            Toggle("启用 AI 与网页即时问答", isOn: $settings.aiEnabled)
                .toggleStyle(.switch)
                .labelsHidden()
                .help("显示即时回答与网页搜索建议（会将查询发送至网络；可随时关闭）")

            infoIndicator

            Spacer(minLength: 0)
        }
    }

    private var providerRow: some View {
        HStack(spacing: 10) {
            Text("模型提供方")
                .frame(width: AppConstants.ThemeUI.labelWidth, alignment: .leading)
                .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 1), weight: .regular))
                .foregroundStyle(themeStore.secondaryTextColor())

            Picker("模型提供方", selection: $settings.aiProvider) {
                ForEach(AIProviderKind.allCases) { kind in
                    Text(kind.title).tag(kind)
                }
            }
            .labelsHidden()
            .frame(maxWidth: 260, alignment: .leading)

            Spacer(minLength: 0)
        }
    }

    private var ollamaRow: some View {
        HStack(spacing: 10) {
            Text("Ollama")
                .frame(width: AppConstants.ThemeUI.labelWidth, alignment: .leading)
                .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 1), weight: .regular))
                .foregroundStyle(themeStore.secondaryTextColor())
            OllamaHostField(host: $settings.ollamaHost, themeStore: themeStore)
                .frame(maxWidth: 180)
            OllamaModelField(
                host: settings.ollamaEndpoint,
                model: $settings.ollamaModel,
                themeStore: themeStore
            )
            .frame(maxWidth: 160)
            Spacer(minLength: 0)
        }
    }

    /// The provider isn't on this machine, so personal context is withheld
    /// unless the user says otherwise. Never a per-query prompt: disclosure is
    /// a policy, and re-asking it would just train people to click through.
    private var remoteContextRow: some View {
        HStack(spacing: 10) {
            Text("个人上下文")
                .frame(width: AppConstants.ThemeUI.labelWidth, alignment: .leading)
                .font(themeStore.uiFont(size: CGFloat(settings.fontSize - 1), weight: .regular))
                .foregroundStyle(themeStore.secondaryTextColor())
            Toggle("发送给远程模型", isOn: $settings.aiAllowRemoteContext)
                .toggleStyle(.switch)
                .help(
                    "当前提供方不在本机运行。关闭时不会将你的日历、剪贴板和记忆信息放入提示词。"
                )
            Spacer(minLength: 0)
        }
    }

    private var infoIndicator: some View {
        Image(systemName: availability.isAvailable ? "checkmark.circle.fill" : "info.circle")
            .font(.system(size: CGFloat(settings.fontSize)))
            .foregroundStyle(
                availability.isAvailable
                    ? Color.green.opacity(0.85)
                    : themeStore.secondaryTextColor()
            )
            .contentShape(Rectangle())
            .accessibilityLabel(Text("AI 可用状态"))
            .hoverTooltip(tooltip)
    }

    private var tooltip: String {
        let base =
            "为你的查询提供即时回答（百科、词义、天气、汇率、加密货币、计算）和网页搜索建议。"
            + "由免费网页数据源（Wikipedia、DuckDuckGo）及所选 AI 模型共同支持。开启时查询会发送至网络。"
        let providerName = settings.aiProvider.title
        switch availability {
        case .available:
            return base + "\n\n\(providerName)：已就绪。"
        case .unavailable(let reason):
            return base + "\n\n\(providerName)：\(reason.userFacingMessage) "
                + "（未启用模型时，网页即时回答与搜索建议仍可正常使用。）"
        }
    }
}
