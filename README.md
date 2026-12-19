<p align="center">
  <img src="NudgeApp/Resources/Assets.xcassets/AppIcon.appiconset/Nudge-256@2x.png" width="128" height="128" alt="Nudge app icon: a folded pointer with a curved trail">
</p>

<h1 align="center">Nudge</h1>

<p align="center"><strong>One session at a time.</strong></p>

<p align="center">
  A native macOS menu bar utility that gently moves the pointer at an interval you choose, and can keep
  your Mac awake, but only while you're away.<br>
  Swift 6 · SwiftUI · Swift Concurrency · macOS 14+ · English and ქართული
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/panel-dark.png">
    <img src="Docs/Screenshots/panel-light.png" width="760" alt="The Nudge panel: setting up a session on the left, a running session counting down to the next nudge on the right">
  </picture>
</p>

A menu bar utility should answer two questions at a glance: *what will happen if I press Start?* and,
once it's running, *what is it doing now?* Nudge's panel is built around exactly those two moments.
Setup shows only the controls the chosen mode uses. A running session becomes a dial, a labeled clock
and a plain account of what's happening, with Pause and Stop right below.

## Features

- **Gentle movement.** Subtle, circular, horizontal, or vertical, every 15 s, 30 s, 1 min, 5 min, or a
  custom interval. The pointer returns to where it was. The panel illustrates the path without moving it;
  "Test real pointer" moves it once on purpose.
- **Out of your way.** "Only when idle" (on by default) never moves the pointer while you use the mouse,
  trackpad, or keyboard. Nudge resumes after the idle time you choose.
- **Keep awake.** Optional IOKit power assertions prevent idle system sleep and, if you want, display sleep.
- **Sessions.** 15 min to 4 hr, a custom length, until a time of day, or until you stop. Pause and resume.
- **Automation.** Pause when the screen locks, the battery is low, or the Mac runs on battery. Launch at
  login, a global shortcut (⌃⌥⌘N by default), and a notification when a session ends.
- **Two languages.** English and Georgian, switched in Settings → General and applied immediately.
- **Private.** No network access, no analytics, no accounts. It never reads what you type.

## A quick tour

Five small tasks that show what Nudge is for. Each takes under a minute.

1. **Keep a download alive for an hour.** Choose **Awake**, leave *Keep display on* off, set the duration
   to **1 hr** and press Start. The Mac stays awake while the screen is free to sleep, and the panel shows how
   long is left.
2. **Move only after you step away.** Choose **Both**, a circle, every 15 s, and *Start after* 1 minute.
   Start, then leave the mouse alone. The panel says it's waiting for idle, then counts down to the next
   nudge. Use the trackpad and Nudge waits for you to go idle again.
3. **Preview before you commit.** Change the path or distance and watch the illustration replay it.
   It never touches your real pointer; **Test real pointer** does, once and on purpose.
4. **Recover from missing access.** Turn Nudge off in System Settings → Privacy & Security →
   Accessibility during a session. It pauses with *Needs access*, says what's missing and offers
   **Allow Access…**, then resumes on its own when you turn access back on. **Awake** never needs that permission at all.
5. **Run it from anywhere.** Press ⌃⌥⌘N to start or pause without opening the panel, or set your own
   shortcut in Settings → Shortcuts.

## Requirements

- macOS 14 Sonoma or later. Liquid Glass styling on macOS 26 and later.
- Xcode 16 or later (built and tested with Xcode 27.2 / Swift 6.4).

## Getting started

```sh
open Nudge.xcodeproj
```

1. Select the **Nudge** target → *Signing & Capabilities* and choose your team. Signing with a real
   development team keeps the Accessibility permission valid across rebuilds; ad-hoc ("Sign to Run
   Locally") builds lose it after every rebuild.
2. Run the **Nudge** scheme. Nudge appears in the menu bar (no Dock icon) and shows a short welcome;
   when you finish or close it, the panel opens once under the icon with a note that Nudge lives there.
   If another copy of Nudge is already running, the new one hands over to it and quits, so quit the
   other copy first when running from Xcode.
3. Allow Accessibility access when asked. Keep-awake works without it.

Command line:

```sh
xcodebuild -project Nudge.xcodeproj -scheme Nudge build
xcodebuild -project Nudge.xcodeproj -scheme Nudge test     # all package tests
Scripts/test.sh                                            # same tests via SwiftPM
```

Use `xcrun swift`, not a `swift` from another toolchain on your `PATH`. Keep DerivedData outside
`~/Desktop`: xcodebuild's test runner can't read privacy-protected folders and will wait for consent.

## Permissions

| Permission | Why | When it's requested |
|---|---|---|
| Accessibility | Posting mouse-moved events requires it. Requested with `CGRequestPostEventAccess`, checked with `AXIsProcessTrusted` (it follows changes made in System Settings while Nudge runs). | Onboarding, or when starting a session that moves the pointer. |
| Notifications | Optional "session complete" banner. | When a session starts with notifications enabled. |
| Login item | Optional launch at login (`SMAppService`). | When you turn it on in Settings. |

Nudge checks Accessibility before every movement and re-checks after posting events. If access is
missing or revoked, the session pauses with **Needs access** and resumes automatically once you allow
it again. It never reports movement as working when it isn't. Nudge does not bypass any macOS security.

No Input Monitoring or Screen Recording permission is needed: idle detection reads only the *time since*
the last input event, and the global shortcut uses `RegisterEventHotKey`, which receives nothing but its
own key combination.

## How it works

### Movement

Nudge posts `mouseMoved` events at the HID level, like a physical mouse, so apps that track presence see
real activity. It never clicks or types. Paths are planned in global display coordinates (points, so
Retina and mixed-resolution setups behave identically), stay on the display that contains the pointer,
flip direction at screen edges, and end exactly where they started. Display bounds are read fresh for
every movement, so connecting or disconnecting monitors needs no special handling.

Local event suppression is set to zero, so your real mouse is never blocked after a synthetic event.
Before each step Nudge confirms the pointer is where it left it. If you moved it, Nudge stops
immediately, doesn't put the pointer back, and treats you as active. It also skips a movement while any
mouse button is held, so drags are never disturbed.

### Idle detection

macOS reports the time since the last hardware input (pointer, trackpad, scroll, keyboard). Because
events Nudge posts may count as input, Nudge remembers the moments it moved the pointer and attributes
input inside those windows to itself, so your idle time keeps growing across nudges. Events Nudge
posts are also tagged in `eventSourceUserData`. Nothing polls in the background: idle time is checked
only when a movement is due, and while waiting, a single re-check is scheduled for the earliest moment
the threshold could be met.

### Keep awake

Moving the pointer is not assumed to prevent sleep. "Keep awake" holds
`PreventUserIdleSystemSleep` and optionally `PreventUserIdleDisplaySleep` assertions while a session runs.
They are released immediately on pause, stop, completion, failure, and quit (and by the kernel if the
process ever exits unexpectedly). Explicit sleep, closing the lid, and locking the screen still work.

### Lifecycle

- Nudge is a menu bar utility (`LSUIElement`): no Dock icon, no main window, and exactly one status item
  for as long as it runs.
- Closing Settings or the welcome window (the close button or ⌘W) never quits it, and nothing about a
  session, its timers or its power assertions depends on a window being open. Only **Quit Nudge** in the
  panel's More menu, or ⌘Q, quits.
- Opening Nudge again from Finder, Spotlight or Launchpad reaches the running copy, which shows its panel.
  A second copy started some other way (another build, `open -n`) hands activation to the first one,
  asks it to show its panel through a local distributed notification, and quits before it creates an
  icon, a global shortcut or any timer.
- Quitting stops the scheduler, releases power assertions, unregisters the global shortcut and removes
  the status item. Launch at login only changes when you turn it on in Settings.
- With the panel closed and no session running, Nudge does no periodic work.

### Session timing

- All scheduling uses a monotonic clock that keeps counting while the Mac sleeps (`ContinuousClock`),
  with one cancellable task sleeping until the next deadline. There are no periodic timers.
- Movement deadlines are anchored to the previous deadline, so delays never accumulate as drift.
- **After sleep or a long delay, missed movements are dropped, never replayed:** at most one movement
  happens on wake, and the schedule restarts from that moment.
- **Fixed-length sessions** (15 min, 1 hr, custom…) count active time: time running or waiting for
  idle, *including* time the Mac spends asleep during a running session. **Paused time never counts**,
  whether you paused or Nudge paused automatically. A session that should have ended during sleep
  completes immediately on wake, without performing the missed movements.
- **"Until a time" sessions** end at that wall-clock time even if paused. A time that has already passed
  today means tomorrow.
- **Pausing** freezes both the time until the next nudge and the remaining session time; resuming
  continues from where it stopped.
- **Automatic pauses are edge-triggered.** A condition (screen locked, battery low, on battery) pauses
  the session when it begins and resumes it when it ends. Resuming manually overrides a condition until
  it changes again. A manual pause is never lifted automatically.
- Mode and duration are fixed for a running session. Interval, style, distance, and idle settings apply
  immediately.

### Languages

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Docs/Screenshots/languages-dark.png">
    <img src="Docs/Screenshots/languages-light.png" width="760" alt="Settings → General with ქართული selected, beside a running session shown in Georgian">
  </picture>
</p>

- English (the source and fallback) and Georgian. Choose in **Settings → General → Language**; the
  panel, Settings, onboarding, the menu bar item's VoiceOver label and notifications switch immediately,
  without relaunching. The choice is saved with the other preferences (`NudgePreferences.language`).
- Each package has its own `Resources/Localizable.xcstrings`; the app target has one too. Code looks
  strings up with the module's `String.localized("…")`, which reads `Localization.language` from
  NudgeCore. That value is ambient like `Locale.current` and observable, so SwiftUI views re-render when
  it changes. Dates, durations and percentages format with `Localization.locale`, which keeps the
  person's region and 12/24-hour clock.
- Key names (Control, Esc, Delete) and macOS pane names (System Settings, Accessibility) stay in English,
  because keyboards print them that way and macOS isn't localized into Georgian.

## Design

The design direction is **Orbit**: deep plum and graphite surfaces, a warm peach accent, and a night-sky
illustration whose thin orbital lines show the path your pointer will take. The path is the focal
point. The graphic stays behind the task and never gets in the way of Start.

- **Mode decides what you see.** Awake hides every movement control; Move hides the display option.
  Dependent rows appear only when they apply, so nothing on screen is there just to be disabled.
- **Color marks selection; words carry meaning.** Position, text and symbols say what a control does,
  and every text pair meets WCAG AA in light and dark mode.
- **Motion explains, then rests.** A changed path plays once (about a second) and stops, with an explicit
  replay. Presses, page changes and reveals take 140–230 ms. Reduce Motion turns all of it off and shows
  the final frame.
- **One clock at a time.** While running, the dial counts down to the next nudge and the session's end
  stays secondary. While waiting for idle it shows no countdown at all, because a ticking clock would
  mislead whenever you keep working.
- **System type, monospaced digits.** Changing numbers never shift the layout, in the panel or in the
  menu bar countdown.

**The mark.** A folded pointer leaves a curved trail in negative space. The color icon and the
monochrome menu bar template share one silhouette; the vector masters live in [`Docs/Brand/`](Docs/Brand).

Tokens, components, every screen and state, and the rules for changing them are in
[`Docs/Design-Context.md`](Docs/Design-Context.md).

## Architecture

MVVM with local Swift packages and protocol-based dependency injection. Arrows point to dependencies.

```
                         NudgeApp (composition root: AppEnvironment)
              ┌───────────────┬───────┴────────┬──────────────────┐
       MenuBarFeature   SettingsFeature   OnboardingFeature   NudgeServices
              └───────┬───────┴────────────────┘                   │
              NudgeDesignSystem                                    │
                      └──────────────────► NudgeCore ◄─────────────┘
```

| Package | Responsibility |
|---|---|
| `NudgeCore` | Domain models with validation, service protocols, `SessionStateMachine`, `ActiveSession` time accounting, `SessionEngine` orchestration, path planning, idle attribution, automation policy, `PreferencesController`. Pure Swift: no UI, no platform services. Also ships `NudgeTestSupport` (manual clock and mocks). |
| `NudgeServices` | Live implementations: CoreGraphics pointer movement, HID idle time, Accessibility, IOKit power assertions and power-source notifications, workspace/lock events, Carbon hotkey, `SMAppService`, UserNotifications, UserDefaults persistence. |
| `NudgeDesignSystem` | Tokens (palette, spacing, radii, metrics, typography, motion), components (countdown ring, status badge, segmented picker, panels, button styles, keycap), theme management, presentation of Core values. |
| `MenuBarFeature` | Menu bar panel and status item: `MenuBarViewModel`, `StatusItemModel`, views. |
| `SettingsFeature` | Settings window: `SettingsViewModel`, panes, shortcut recorder. |
| `OnboardingFeature` | Welcome, Accessibility, and ready steps: `OnboardingViewModel`, views. |

Notes:
- **Menu bar:** `MenuBarPanelController` owns one `NSStatusItem` and a borderless, non-activating panel
  that hosts `MenuBarView`. SwiftUI's `MenuBarExtra` can't be opened from code, which first launch and
  reopening need. The panel follows its content's ideal size with its top edge pinned under the menu
  bar, and closes on a click elsewhere, Escape or ⌘W. It reports its visibility through window
  occlusion, so the countdown ticks only while it's open. The status item image is rendered with
  monospaced digits so a menu bar countdown never changes width.
- **Settings:** the native `Settings` scene. **Onboarding:** an AppKit-hosted window, so it can appear at
  first launch without a main window.
- **Future features** fit the existing seams: presets are stored `SessionConfiguration` values; schedules
  and app-specific rules are callers of `SessionEngine.start()`; App Intents and Shortcuts can call the
  same engine methods as the global shortcut.

```
Nudge/
├── Nudge.xcodeproj
├── NudgeApp/            NudgeApp.swift, Application/, DependencyInjection/, Resources/
├── Packages/            NudgeCore, NudgeServices, NudgeDesignSystem, MenuBarFeature, SettingsFeature, OnboardingFeature
├── Tools/SnapshotRenderer   renders every screen for design review
├── Scripts/             test.sh, snapshots.sh
└── Docs/                QA-Checklist.md, Design-Context.md, Brand/ (icon and menu bar mark vector masters),
                         Screenshots/ (README images)
```

## Testing

254 Swift Testing tests across all packages, deterministic and permission-free: a `ManualClock` drives
time and every system service is mocked. They cover the state machine, pause/resume and expiry
accounting, drift-free scheduling and no-burst wake handling, task cancellation, idle attribution,
automatic pausing, permission loss and recovery, path planning on single and multiple displays,
validation, preferences persistence and migration, Georgian lookups and catalog completeness, power-source parsing, view models (including which
controls each state shows), every live-session presentation, the movement illustration's geometry, and
onboarding.

`Scripts/snapshots.sh <dir> [en|ka]` renders every popover state, Settings pane, and onboarding step in light and
dark mode, plus a design-system gallery, in English or Georgian. The README images in `Docs/Screenshots` are
made from these renders. Liquid Glass is composited by the window server and doesn't appear in them.

Behavior that needs a real Mac (actual pointer movement, sleep and wake, locking, battery transitions,
permissions) is covered by [`Docs/QA-Checklist.md`](Docs/QA-Checklist.md).

## Privacy

No backend, accounts, networking, analytics, or tracking. Preferences are stored locally in user
defaults. Nudge reads only timestamps of recent input, never contents, and registers a single global
key combination.

## Distribution

Nudge is unsandboxed because posting input events isn't permitted in the App Sandbox, so it can't ship
on the Mac App Store. Distribute it outside the store with a Developer ID certificate and notarization.
The Hardened Runtime is enabled, and no entitlements are required.

## Known limitations

- Whether synthetic pointer events reset a particular app's "away" timer depends on how that app measures
  activity. Use **Move & keep awake** if you also need to prevent sleep.
- Closing the lid sleeps a MacBook regardless of power assertions (unless running in clamshell mode with
  an external display).
- Screen-lock detection relies on the `com.apple.screenIsLocked` distributed notifications, which are
  widely used but not formally documented. Fast user switching is detected with public APIs.
- Pausing on low battery checks the internal battery only. UPS units are ignored.
- On recent macOS versions the menu bar item is hosted by the system and can be hidden in
  System Settings → Menu Bar. If the icon doesn't appear, check that setting; opening Nudge from Finder
  or Spotlight still shows the panel at the top right of the screen.
- The app icon is a classic asset-catalog icon. macOS 26's layered Liquid Glass icons need an Icon
  Composer `.icon` file, which wasn't created here.
- The name "Nudge" is also used by an unrelated open-source macOS tool. Check for naming conflicts
  before publishing.
