import NudgeDesignSystem
import SwiftUI

public struct OnboardingView: View {
    private let viewModel: OnboardingViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(viewModel: OnboardingViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(spacing: 0) {
            ZStack {
                switch viewModel.step {
                case .welcome: WelcomeStep()
                case .permission: PermissionStep(viewModel: viewModel)
                case .ready: ReadyStep(shortcutText: viewModel.shortcutText, iconStyle: viewModel.menuBarIcon)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, Spacing.xxLarge + Spacing.small)
            .transition(transition)
            .id(viewModel.step)

            OnboardingFooter(viewModel: viewModel)
        }
        .frame(width: Metrics.onboardingSize.width, height: Metrics.onboardingSize.height)
        .background(Palette.canvasGradient)
        .background(alignment: .top) {
            LinearGradient(colors: [Palette.glow, .clear], startPoint: .top, endPoint: .center)
                .ignoresSafeArea()
        }
        .tint(Palette.accent)
        .appLocale()
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.pageTransition), value: viewModel.step)
    }

    private var transition: AnyTransition {
        reduceMotion
            ? .opacity
            : .asymmetric(
                insertion: .opacity.combined(with: .offset(x: Metrics.pageTransitionOffset)),
                removal: .opacity.combined(with: .offset(x: -Metrics.pageTransitionOffset))
            )
    }
}

private struct OnboardingFooter: View {
    let viewModel: OnboardingViewModel

    private static let primaryButtonWidth: CGFloat = 200

    var body: some View {
        HStack(spacing: Spacing.medium) {
            PageIndicator(current: viewModel.step)
            Spacer()
            if viewModel.canGoBack {
                Button(String.localized("Back"), action: viewModel.goBack)
                    .buttonStyle(QuietButtonStyle())
            }
            primaryButton
                .frame(width: Self.primaryButtonWidth)
        }
        .padding(.horizontal, Spacing.xxLarge)
        .padding(.vertical, Spacing.xLarge)
    }

    @ViewBuilder
    private var primaryButton: some View {
        switch viewModel.step {
        case .welcome:
            Button(String.localized("Continue"), action: viewModel.advance)
                .primaryActionStyle()
                .keyboardShortcut(.defaultAction)
        case .permission where !viewModel.isPermissionGranted:
            Button(String.localized("Open System Settings"), action: viewModel.requestAccess)
                .primaryActionStyle()
                .keyboardShortcut(.defaultAction)
        case .permission:
            Button(String.localized("Continue"), action: viewModel.advance)
                .primaryActionStyle()
                .keyboardShortcut(.defaultAction)
        case .ready:
            Button(String.localized("Get Started"), action: viewModel.finish)
                .primaryActionStyle()
                .keyboardShortcut(.defaultAction)
        }
    }
}

private struct PageIndicator: View {
    let current: OnboardingViewModel.Step

    private static let dotSize: CGFloat = 6
    private static let activeWidth: CGFloat = 18

    var body: some View {
        HStack(spacing: Spacing.xSmall + 2) {
            ForEach(OnboardingViewModel.Step.allCases, id: \.self) { step in
                Capsule()
                    .fill(step == current ? Palette.accent : Palette.ringTrack)
                    .frame(width: step == current ? Self.activeWidth : Self.dotSize, height: Self.dotSize)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String.localized("Step \(current.rawValue + 1) of \(OnboardingViewModel.Step.allCases.count)"))
    }
}
