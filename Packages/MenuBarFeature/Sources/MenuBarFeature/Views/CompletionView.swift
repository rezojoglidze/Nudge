import NudgeDesignSystem
import SwiftUI

/// A timed session ended. Closing the panel also returns to setup.
struct CompletionView: View {
    let viewModel: MenuBarViewModel

    var body: some View {
        VStack(spacing: Spacing.small) {
            Image(systemName: "checkmark.circle")
                .font(Typography.emptyStateSymbol)
                .foregroundStyle(Palette.accent)
                .padding(.bottom, Spacing.xSmall)
                .accessibilityHidden(true)
            Text(String.localized("Session complete"))
                .font(Typography.stateTitle)
                .tracking(Typography.stateTitleTracking)
                .accessibilityAddTraits(.isHeader)
            Text(viewModel.completionSummary)
                .font(Typography.supporting)
                .foregroundStyle(Palette.secondaryText)
                .multilineTextAlignment(.center)
            Button(String.localized("Back to setup"), action: viewModel.acknowledgeCompletion)
                .buttonStyle(TextActionButtonStyle())
                .padding(.top, Spacing.xSmall)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.xxLarge)
    }
}
