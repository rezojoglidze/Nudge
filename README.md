<p align="center">
  <img src="NudgeApp/Resources/Assets.xcassets/AppIcon.appiconset/Nudge-256@2x.png" width="128" height="128" alt="Nudge app icon: a folded pointer with a curved trail">
</p>

<h1 align="center">Nudge</h1>

<p align="center"><strong>One session at a time.</strong></p>

<p align="center">
  A native macOS menu bar utility that gently moves the pointer at an interval you choose, and can keep
  your Mac awake, but only while you're away.<br>
  Swift 6 · SwiftUI · macOS 14+ · English and ქართული
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/panel-dark.png">
    <img src="Docs/Screenshots/panel-light.png" width="760" alt="The Nudge panel: setting up a session on the left, a running session counting down to the next nudge on the right">
  </picture>
</p>

## Features

- **Gentle movement.** Subtle, circular, horizontal, or vertical, every 15 s to 5 min or a custom
  interval. The pointer returns to where it was. The panel previews the path without moving it.
- **Out of your way.** "Only when idle" (on by default) never moves the pointer while you use the mouse,
  trackpad, or keyboard.
- **Keep awake.** Optional power assertions prevent idle system sleep and, if you want, display sleep.
- **Sessions.** 15 min to 4 hr, a custom length, until a time of day, or until you stop.
- **Automation.** Pause on screen lock, low battery, or battery power. Launch at login, a global shortcut
  (⌃⌥⌘N by default), and a notification when a session ends.
- **Two languages.** English and Georgian, switched in Settings → General and applied immediately.
- **Private.** No network access, no analytics, no accounts. It never reads what you type.

## Getting started

Requires macOS 14 or later and Xcode 16 or later.

```sh
open Nudge.xcodeproj
```

1. Choose your team under the **Nudge** and **Nudge Dev** targets → *Signing & Capabilities*. A real team
   keeps the Accessibility permission valid across rebuilds; ad-hoc builds lose it every time.
2. Run the **Nudge Dev** scheme while developing. It builds *Nudge Dev* (`com.joglika.nudge.dev`), which keeps
   its own preferences, Accessibility permission and login item, so it never touches an installed Nudge. The
   **Nudge** scheme builds the release app (`com.joglika.nudge`). Either one appears in the menu bar (no Dock
   icon) with a short welcome. If another copy of the *same* app is already running, the new one hands over to
   it and quits, so quit that copy first. Nudge and Nudge Dev can run side by side, but they share the default
   global shortcut, so only the one that started first gets it.
3. Allow Accessibility access when asked. Keep-awake works without it.

```sh
xcodebuild -project Nudge.xcodeproj -scheme Nudge build          # release app
xcodebuild -project Nudge.xcodeproj -scheme "Nudge Dev" build    # dev app
xcodebuild -project Nudge.xcodeproj -scheme Nudge test     # all package tests
Scripts/test.sh                                            # same tests via SwiftPM
```

Use `xcrun swift`, not a `swift` from another toolchain. Keep DerivedData outside `~/Desktop`, or the test
runner will wait for a privacy consent it can't show.

## Permissions

| Permission | Why |
|---|---|
| Accessibility | Posting mouse-moved events requires it. Asked for in onboarding, or when a session that moves the pointer starts. |
| Notifications | Optional "session complete" banner. |
| Login item | Optional launch at login. Asked for when you turn it on in Settings. |

If access is missing or revoked, the session pauses with **Needs access** and resumes on its own once you
allow it again. Nudge never reports movement as working when it isn't, and needs no Input Monitoring or
Screen Recording permission: it reads only the *time since* the last input, never its contents.

## Languages

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/languages-dark.png">
    <img src="Docs/Screenshots/languages-light.png" width="760" alt="Settings → General with ქართული selected, beside a running session shown in Georgian">
  </picture>
</p>

Pick **English** or **ქართული** in **Settings → General → Language**. Everything switches immediately,
without relaunching, and the choice is saved with your other preferences. Each module keeps its strings in
its own `Resources/Localizable.xcstrings`; see [How it works](Docs/How-It-Works.md#languages) for the
details.

## Design

The direction is **Orbit**: deep plum and graphite surfaces, a warm peach accent, and a night-sky
illustration whose thin orbital lines show the path your pointer will take.

- **Mode decides what you see.** Awake hides every movement control; Move hides the display option.
- **Color marks selection; words carry meaning.** Every text pair meets WCAG AA in light and dark.
- **Motion explains, then rests.** A changed path plays once and stops. Reduce Motion shows the final frame.
- **One clock at a time.** Running counts down to the next nudge; waiting for idle shows no countdown, because
  a ticking clock would mislead while you keep working.

The mark is a folded pointer with a curved trail; vector masters are in [`Docs/Brand/`](Docs/Brand).
Tokens, components and every screen are in [`Docs/Design-Context.md`](Docs/Design-Context.md).

## Under the hood

MVVM with local Swift packages and protocol-based dependency injection:

| Package | Responsibility |
|---|---|
| `NudgeCore` | Models, service protocols, session state machine and engine, preferences. Pure Swift. |
| `NudgeServices` | Live CoreGraphics, IOKit, Carbon, `SMAppService` and notification implementations. |
| `NudgeDesignSystem` | Tokens, components, and presentation of Core values. |
| `MenuBarFeature` · `SettingsFeature` · `OnboardingFeature` | The panel, the Settings window, and the first-launch flow. |

Only `NudgeApp` constructs live services. Timing uses one monotonic clock and one cancellable task, with
no periodic timers, and missed movements after sleep are dropped, never replayed. Movement, idle detection,
power assertions, the menu bar lifecycle, session timing and the full package diagram are in
[`Docs/How-It-Works.md`](Docs/How-It-Works.md).

## Testing

254 deterministic, permission-free Swift Testing tests: a `ManualClock` drives time and every system
service is mocked.

`Scripts/snapshots.sh <dir> [en|ka]` renders every panel state, Settings pane and onboarding step in light
and dark mode. The images above come from it. Liquid Glass doesn't appear in these renders.

Behavior that needs a real Mac (pointer movement, sleep and wake, locking, battery, permissions) is in
[`Docs/QA-Checklist.md`](Docs/QA-Checklist.md).

## Distribution

Nudge is unsandboxed, because posting input events isn't allowed in the App Sandbox, so it can't ship on the
Mac App Store. Distribute it with a Developer ID certificate and notarization. The Hardened Runtime is
enabled and no entitlements are required.

## Known limitations

- Whether synthetic pointer events reset an app's "away" timer depends on how that app measures activity.
  Use **Move & keep awake** if you also need to prevent sleep.
- Closing a MacBook's lid sleeps it regardless of power assertions, unless it runs in clamshell mode.
- Screen-lock detection uses the `com.apple.screenIsLocked` notifications, which are widely used but not
  formally documented. Low-battery pausing checks the internal battery only.
- The menu bar item can be hidden in System Settings → Menu Bar. If the icon is missing, check there;
  opening Nudge from Finder or Spotlight still shows the panel.
- The app icon is a classic asset-catalog icon. macOS 26's layered Liquid Glass icon needs an Icon Composer
  file that doesn't exist yet.
- The name "Nudge" is also used by an unrelated open-source macOS tool. Check for conflicts before publishing.
