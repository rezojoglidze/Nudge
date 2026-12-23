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
- **Private.** No accounts, and it never reads what you type. A few anonymous usage statistics go to Google Analytics
  for Firebase, with a switch in Settings; see [Analytics](#analytics) and the [Privacy Policy](Docs/Privacy-Policy.md).

## Getting started

Requires macOS 14 or later and Xcode 26 or later (the Firebase SDK needs Swift 6.2).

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
4. Optional, for usage statistics and remote settings: put each app's `GoogleService-Info.plist` in
   `Configuration/Prod/` (Nudge) and `Configuration/Dev/` (Nudge Dev). They aren't in the repository; a build
   copies the one that exists and skips Firebase otherwise.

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

## Analytics

Nudge sends anonymous usage events to Google Analytics for Firebase, one name per kind of thing, with the
specifics in parameters:

| Event | Parameters |
|---|---|
| `screen_view` | `screen_name` (`panel_setup`, `panel_session`, `panel_completed`, `settings_general` … `settings_about`, `onboarding_welcome` … `onboarding_ready`), `screen_class` |
| `session_started` | mode, duration and interval presets, style, idle rule, display setting, local hour and weekday |
| `session_paused` · `session_resumed` | `reason` / `after`: `user`, `screen_locked`, `low_battery`, `on_battery_power`, `accessibility_revoked` |
| `session_ended` | `end_reason` (`completed`, `stopped`, `failed`, `app_quit`, `interrupted`), active minutes, nudges |
| `setting_changed` | `setting` and `value`, reported once a setting has stayed the same for 2 seconds |
| `active_day` | once a day while a session runs |
| `permission_blocked` | once a day at most |
| `onboarding_completed` | whether access was granted and every step seen |
| `settings_snapshot` | every setting, once a week |

A screen counts only when its window is visible and it changes, never on a re-render. Events carry presets rather than exact custom values, plus
Nudge's language, whether it's a laptop and the processor type. Firebase adds its own automatic data: an app
instance ID, the app and macOS versions, the Mac model, the Mac's language, an approximate location from the IP
address, and the `first_open`, `session_start`, `user_engagement`, `app_update` and `os_update` events. The
[Privacy Policy](Docs/Privacy-Policy.md) lists every property.

- **The switch.** Settings → General → Usage statistics. Turning it off stops collection at once and resets the
  app instance ID; the choice is saved with the other preferences.
- **The default.** In the EEA, the UK and Switzerland statistics are off until turned on, because storing an
  analytics identifier needs consent there. Elsewhere they're on until turned off. The region comes from the Mac's
  settings, not the network. There's no consent prompt or extra onboarding step. Collection is off in the
  Info.plist, so Firebase collects nothing, not even `first_open`, until Nudge allows it.
- **Never.** Keystrokes, pointer positions, app or window names, files, screenshots, names or emails. Advertising
  storage, ad personalization, the advertising ID, automatic screen reporting and app-delegate swizzling are off.
- **The Xcode console** shows every event as `[Analytics] <name>` with one aligned property per line (debug level, subsystem
  `com.joglika.nudge`, category `Analytics`, not stored on disk).
- **Which builds send.** Nudge Dev sends in every configuration, to its own Firebase app, and its scheme passes
  `-FIRDebugEnabled` so events appear in Firebase DebugView within seconds. Release builds of Nudge send to the
  release app. Debug builds of Nudge only log, and keep Firebase collection off.

Firebase Remote Config's `analytics_enabled` (default `true`) can switch statistics off for everyone. Without a
network Nudge uses the last fetched values or the defaults. Remote Config doesn't depend on Analytics. No other
Firebase service (Crashlytics, Performance, Messaging) is included.

As a menu bar app Nudge is rarely the active app, so Firebase's own engagement time and `session_start` undercount
use; `active_day` and the session events are the reliable measures.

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
| `NudgeCloudServices` | The Firebase Analytics and Remote Config implementations: the only package with third-party code. |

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

Nudge is distributed on the Mac App Store, so it runs in the App Sandbox. Posting pointer events needs the
PostEvent privilege, which the sandbox allows; System Settings lists it under Accessibility. The entitlements
(`NudgeApp/Nudge.entitlements`, both targets) are the App Sandbox, outgoing network connections (Firebase), and a
keychain access group for the app's own bundle identifier: Firebase keeps its installation ID in the
data-protection keychain, which on macOS fails with `-34018` without one. Because of that group each build needs a
provisioning profile, which Xcode's automatic signing creates. The Hardened Runtime is enabled. The store listing,
App Store Connect steps and review notes are in [App Store](Docs/App-Store.md).

## Known limitations

- Whether synthetic pointer events reset an app's "away" timer depends on how that app measures activity.
  Use **Move & keep awake** if you also need to prevent sleep.
- Closing a MacBook's lid sleeps it regardless of power assertions, unless it runs in clamshell mode.
- Screen-lock detection uses the `com.apple.screenIsLocked` notifications, which are widely used but not
  formally documented. Low-battery pausing checks the internal battery only.
- The menu bar item can be hidden in System Settings → Menu Bar. If the icon is missing, check there;
  opening Nudge from Finder or Spotlight still shows the panel.
- In the App Sandbox, whether Nudge notices Accessibility being granted without a relaunch depends on macOS.
- The app icon is a classic asset-catalog icon. macOS 26's layered Liquid Glass icon needs an Icon Composer
  file that doesn't exist yet.
- The name "Nudge" is also used by an unrelated open-source macOS tool. Check for conflicts before publishing.
