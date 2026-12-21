# Nudge

Native macOS menu bar utility that nudges the pointer at an interval and can keep the Mac awake.
Swift 6, SwiftUI, Observation, Swift Concurrency. macOS 14+, Liquid Glass on macOS 26+.

## Git rules (mandatory)

- Never use Claude or Anthropic as a Git commit author or committer.
- Always commit as **Rezo Joglidze <rezojoglidze7@gmail.com>**. This identity is configured locally
  for this repository only (`git config --local`). Never modify global Git settings.
- Never add `Co-Authored-By` trailers or any AI-generated attribution to commit messages or PRs.
- Before every commit, verify author and committer: `git config user.name && git config user.email`,
  and after committing, `git log -1 --format='%an <%ae> | %cn <%ce>'`.
- Never commit or push without the user's explicit approval for that specific commit or push.

## Toolchain

- `swift` on `PATH` may be an old swiftly toolchain. Always use `xcrun swift …` and `xcodebuild`.
- Keep DerivedData **outside `~/Desktop`**: test runners launched by xcodebuild can't read
  privacy-protected folders and hang waiting for consent. Use the default DerivedData location.

## Commands

```sh
open Nudge.xcodeproj                                                    # develop in Xcode
xcodebuild -project Nudge.xcodeproj -scheme Nudge build                 # build the app (prod)
xcodebuild -project Nudge.xcodeproj -scheme "Nudge Dev" build           # build the dev app
xcodebuild -project Nudge.xcodeproj -scheme Nudge test                  # all package tests
Scripts/test.sh                                                         # same, via SwiftPM (fast)
xcrun swift test --package-path Packages/NudgeCore                      # one package
Scripts/snapshots.sh /tmp/nudge-snapshots [en|ka]                       # render every screen, light + dark
```

Two app targets share the `NudgeApp/` folder and the same packages: **Nudge** (prod, `com.joglika.nudge`) and
**Nudge Dev** (`com.joglika.nudge.dev`, display name "Nudge Dev", compiled with the `NUDGE_DEV` condition). They
differ only in their build settings, so a build setting that applies to the app belongs in both targets, and
dev/prod behavior is chosen with `#if NUDGE_DEV`, never by comparing bundle identifier strings. Each target's
"Copy Service Configuration" phase copies `Configuration/<Prod|Dev>/` (Firebase and PostHog plists, git-ignored)
into the bundle when present; builds without them skip those services.

## Architecture

```
NudgeCore            domain models, service protocols, state machine, SessionEngine, PreferencesController
  └ NudgeTestSupport ManualClock + mocks of every protocol (test targets only)
NudgeDesignSystem    tokens, components, presentation of Core values        → NudgeCore
NudgeServices        CoreGraphics / IOKit / Carbon / SMAppService / UN impls → NudgeCore
MenuBarFeature       popover + status item                                  → Core, DesignSystem
SettingsFeature      Settings scene                                         → Core, DesignSystem
OnboardingFeature    first-launch flow                                      → Core, DesignSystem
NudgeCloudServices   PostHog analytics, Firebase Remote Config (only 3rd-party code) → NudgeCore
NudgeApp (Xcode)     composition root only (AppEnvironment)                 → everything
```

Dependency rules:
- Features never import other features or `NudgeServices`; they depend on Core protocols.
- Core imports nothing above it. DesignSystem may import Core only to present its value types.
- Only `AppEnvironment` constructs live services. Everything else receives dependencies via `init`.

Key types:
- `SessionStateMachine`: pure, validated transitions. `ActiveSession`: pure time accounting.
- `SessionEngine` (`@MainActor @Observable`): the single source of session state. One scheduler task
  sleeps until `nextDeadline()`; every transition cancels and recreates it.
- `PreferencesController`: the single source of preferences; persists on every `update`.

## Conventions

- MVVM: views are declarative and hold no logic. View models are `@MainActor @Observable final class`,
  expose computed get/set properties for bindings, and call the engine or preferences for changes.
- Service protocols are `@MainActor`. Test with `TestEnvironment` + `ManualClock`, never real time.
- No force unwraps, no `try!`, no singletons beyond system APIs, no dead code, no explanatory comments
  for obvious code. Doc comments explain *why*, not *what*.
- Prefer typed throws for domain validation (`throws(ConfigurationError)`).
- Wrap macOS 26 APIs in `#if compiler(>=6.2)` + `if #available(macOS 26.0, *)` with a pre-26 fallback.
- Localization: English and Georgian. Every user-facing string goes through the module's
  `String.localized("…")` (never a bare `Text("…")` literal, which looks in the app bundle) and gets a `ka`
  entry in that module's `Resources/Localizable.xcstrings`; `LocalizationTests` fails on a missing one.
  Format dates, durations and numbers with `Localization.locale`. Only `AppEnvironment` sets
  `Localization.language`; tests pass an explicit language instead.
- Verify SF Symbols exist on macOS 14 before using them (`DesignSystemTests` checks menu bar glyphs).

## Design system rules

Current screens, tokens, states, and redesign constraints are in `Docs/Design-Context.md`.
Read it before changing layout, color, type, or components.

- No literal colors, spacing, radii, or font sizes in feature views: use `Palette`, `Spacing`,
  `Radius`, `Metrics`, `Typography`, `Motion`. Add a token rather than a one-off value.
- Animations go through `Motion.respecting(reduceMotion:_:)`.
- Custom controls must expose native semantics to VoiceOver (see `SegmentedPicker`).
- Review visual changes with `Scripts/snapshots.sh` in light and dark mode before finishing.
  Liquid Glass does not appear in offscreen renders; check it in the running app.

## Feature workflow

1. Model and validate in Core (pure types first), with tests.
2. Add or extend a service protocol in Core; implement it in Services; add a mock in NudgeTestSupport.
3. Expose state through a view model; write view model tests with `TestEnvironment`.
4. Build the view from design-system components.
5. Wire new live services in `AppEnvironment` only.
6. Run `xcodebuild … test`, build the app, render snapshots, update README and `Docs/QA-Checklist.md`.

## Review checklist

- [ ] Dependency direction respected; no feature-to-feature or feature-to-Services imports.
- [ ] No business logic in views; new logic has deterministic tests (no sleeps, no real cursor).
- [ ] Every Task cancelled or bounded; closures capture `[weak self]` where they outlive the call.
- [ ] Power assertions released on pause, stop, completion, failure, and quit.
- [ ] Nothing ticks while the popover is closed, except an enabled menu bar countdown.
- [ ] Network only through `NudgeCloudServices` (PostHog EU analytics, Firebase Remote Config), started only in
      `AppEnvironment`. New events go through `AnalyticsEvent` factories with closed values, respect
      `AnalyticsPolicy`, and are listed in `Docs/Privacy-Policy.md`. Never send keystrokes, pointer positions,
      app or window names, or files. Only input *timestamps* are read.
- [ ] VoiceOver labels, keyboard access, Reduce Motion, and contrast checked.
- [ ] Light and dark mode reviewed; macOS 14 fallback considered for any macOS 26 API.
