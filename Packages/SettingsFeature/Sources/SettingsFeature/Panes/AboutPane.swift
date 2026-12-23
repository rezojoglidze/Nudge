import NudgeDesignSystem
import SwiftUI

struct AboutPane: View {
    let appInfo: AppInfo
    private static let privacyPolicy = URL(string: "https://github.com/rezojoglidze/Nudge/blob/main/Docs/Privacy-Policy.md")

    private static var privacyPoints: [(symbol: String, title: String, detail: String)] {
        [
            ("chart.bar", .localized("Usage statistics"), .localized("Anonymous usage goes to Google Analytics for Firebase, as you choose in Settings → General. No accounts.")),
            ("eye.slash", .localized("No personal data"), .localized("Never what you type, where the pointer is, or which apps you use.")),
            ("keyboard", .localized("Private idle detection"), .localized("Only the time since your last input is checked.")),
            ("internaldrive", .localized("Local preferences"), .localized("Settings stay on this Mac.")),
        ]
    }

    private let columns = [
        GridItem(.flexible(), spacing: Spacing.medium, alignment: .topLeading),
        GridItem(.flexible(), spacing: Spacing.medium, alignment: .topLeading),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: SettingsLayout.sectionSpacing + Spacing.xSmall) {
            VStack(spacing: Spacing.small) {
                AppIconView(size: Metrics.aboutIconSize)
                    .shadow(color: Palette.shadow, radius: Metrics.iconShadowRadius / 2, y: Metrics.iconShadowOffset / 2)
                Text(appInfo.name)
                    .font(Typography.pageTitle)
                    .tracking(Typography.pageTitleTracking)
                    .accessibilityAddTraits(.isHeader)
                Text(appInfo.versionLine)
                    .font(Typography.supporting)
                    .foregroundStyle(Palette.secondaryText)
                    .textSelection(.enabled)
                Text(String.localized("Gently moves your pointer or keeps your Mac awake from the menu bar."))
                    .font(Typography.label)
                    .foregroundStyle(Palette.titleText)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: Metrics.settingsReadingWidth)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.xSmall)
            }
            .frame(maxWidth: .infinity)
            SettingsSection(.localized("Privacy")) {
                LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.large - 1) {
                    ForEach(Self.privacyPoints, id: \.symbol) { point in
                        HStack(alignment: .top, spacing: Spacing.small + 2) {
                            Image(systemName: point.symbol)
                                .font(Typography.rowSymbol)
                                .foregroundStyle(Palette.accent)
                                .frame(width: Metrics.rowIconWidth)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                                Text(point.title)
                                    .font(Typography.labelEmphasized)
                                Text(point.detail)
                                    .font(Typography.supporting)
                                    .foregroundStyle(Palette.secondaryText)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.top, Spacing.xSmall)
                if let privacyPolicy = Self.privacyPolicy {
                    Link(String.localized("Privacy Policy"), destination: privacyPolicy)
                        .buttonStyle(TextActionButtonStyle())
                        .padding(.leading, -Spacing.small + 2)
                }
            }
            if !appInfo.copyright.isEmpty {
                Footnote(appInfo.copyright)
            }
        }
    }
}
