import NudgeDesignSystem
import SwiftUI

struct AboutPane: View {
    let appInfo: AppInfo

    private static let privacyPoints: [(symbol: String, title: String, detail: String)] = [
        ("network.slash", "Works entirely offline", "No accounts, servers, or network requests."),
        ("eye.slash", "No analytics or tracking", "Nothing about how you use Nudge is collected."),
        ("keyboard", "Never reads what you type", "It only checks how long ago you last used the Mac."),
        ("internaldrive", "Settings stay on this Mac", "Stored locally in your user preferences."),
    ]

    var body: some View {
        VStack(spacing: Spacing.large) {
            VStack(spacing: Spacing.small) {
                AppIconView(size: Metrics.onboardingIconSize)
                Text(appInfo.name)
                    .font(Typography.displayTitle)
                Text("Version \(appInfo.version) (\(appInfo.build))")
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                Text("Keeps your Mac awake and your status active, only while you’re away.")
                    .font(Typography.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Panel {
                ForEach(Array(Self.privacyPoints.enumerated()), id: \.offset) { index, point in
                    if index > 0 {
                        PanelDivider()
                    }
                    HStack(alignment: .top, spacing: Spacing.medium) {
                        Image(systemName: point.symbol)
                            .font(Typography.inlineSymbol)
                            .foregroundStyle(Palette.accent)
                            .frame(width: Metrics.rowIconWidth)
                        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                            Text(point.title)
                                .font(Typography.title)
                            Text(point.detail)
                                .font(Typography.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, Spacing.medium)
                    .padding(.vertical, Spacing.small + 2)
                    .accessibilityElement(children: .combine)
                }
            }
            Text(appInfo.copyright)
                .font(Typography.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(Spacing.xxLarge)
    }
}
