# How Nudge works

The details behind the [README](../README.md): permissions, movement, idle detection, timing, localization
and the package layout. For screens, tokens and components see [Design-Context.md](Design-Context.md);
for what to check on a real Mac see [QA-Checklist.md](QA-Checklist.md).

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

Nudge runs in the App Sandbox. Posting pointer events needs the PostEvent privilege, which the sandbox allows and
System Settings lists under Accessibility. Access counts when either `CGPreflightPostEventAccess` or
`AXIsProcessTrusted` reports it: the first keeps the answer it had at launch; the second follows System Settings
live where macOS reports it to a sandboxed app.

## Movement

Nudge posts `mouseMoved` events at the HID level, like a physical mouse, so apps that track presence see
real activity. It never clicks or types. Paths are planned in global display coordinates (points, so
Retina and mixed-resolution setups behave identically), stay on the display that contains the pointer,
flip direction at screen edges, and end exactly where they started. Display bounds are read fresh for
every movement, so connecting or disconnecting monitors needs no special handling.

Local event suppression is set to zero, so your real mouse is never blocked after a synthetic event.
Before each step Nudge confirms the pointer is where it left it. If you moved it, Nudge stops
immediately, doesn't put the pointer back, and treats you as active. It also skips a movement while any
mouse button is held, so drags are never disturbed.

## Idle detection

macOS reports the time since the last hardware input (pointer, trackpad, scroll, keyboard). Because
events Nudge posts may count as input, Nudge remembers the moments it moved the pointer and attributes
input inside those windows to itself, so your idle time keeps growing across nudges. Events Nudge
posts are also tagged in `eventSourceUserData`. Nothing polls in the background: idle time is checked
only when a movement is due, and while waiting, a single re-check is scheduled for the earliest moment
the threshold could be met.

## Keep awake

Moving the pointer is not assumed to prevent sleep. "Keep awake" holds
`PreventUserIdleSystemSleep` and optionally `PreventUserIdleDisplaySleep` assertions while a session runs.
They are released immediately on pause, stop, completion, failure, and quit (and by the kernel if the
process ever exits unexpectedly). Explicit sleep, closing the lid, and locking the screen still work.

## Lifecycle

- Nudge is a menu bar utility (`LSUIElement`): no Dock icon, no main window, and exactly one status item
  for as long as it runs.
- Closing Settings or the welcome window (the close button or ⌘W) never quits it, and nothing about a
  session, its timers or its power assertions depends on a window being open. Only **Quit Nudge** in the
  panel's More menu, or ⌘Q, quits.
- Opening Nudge again from Finder, Spotlight or Launchpad reaches the running copy, which shows its panel.
  A second copy started some other way (another build, `open -n`) hands activation to the first one,
  asks it to show its panel through a local distributed notification, and quits before it creates an
  icon, a global shortcut or any timer. Copies are matched by bundle identifier, so the dev build
  (`com.joglika.nudge.dev`) runs next to the release app instead of handing over to it.
- Quitting stops the scheduler, releases power assertions, unregisters the global shortcut and removes
  the status item. Launch at login only changes when you turn it on in Settings.
- With the panel closed and no session running, Nudge does no periodic work.

## Session timing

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

## Languages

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

## Architecture

MVVM with local Swift packages and protocol-based dependency injection. Arrows point to dependencies.

```
                         NudgeApp (composition root: AppEnvironment)
              ┌───────────────┬───────┴────────┬──────────────────┬────────────────────┐
       MenuBarFeature   SettingsFeature   OnboardingFeature   NudgeServices   NudgeCloudServices
              └───────┬───────┴────────────────┘                   │                    │
              NudgeDesignSystem                                    │                    │
                      └──────────────────► NudgeCore ◄─────────────┴────────────────────┘
```

| Package | Responsibility |
|---|---|
| `NudgeCore` | Domain models with validation, service protocols, `SessionStateMachine`, `ActiveSession` time accounting, `SessionEngine` orchestration, path planning, idle attribution, automation policy, `PreferencesController`. Pure Swift: no UI, no platform services. Also ships `NudgeTestSupport` (manual clock and mocks). |
| `NudgeServices` | Live implementations: CoreGraphics pointer movement, HID idle time, Accessibility, IOKit power assertions and power-source notifications, workspace/lock events, Carbon hotkey, `SMAppService`, UserNotifications, UserDefaults persistence. |
| `NudgeDesignSystem` | Tokens (palette, spacing, radii, metrics, typography, motion), components (countdown ring, status badge, segmented picker, panels, button styles, keycap), theme management, presentation of Core values. |
| `MenuBarFeature` | Menu bar panel and status item: `MenuBarViewModel`, `StatusItemModel`, views. |
| `SettingsFeature` | Settings window: `SettingsViewModel`, panes, shortcut recorder. |
| `OnboardingFeature` | Welcome, Accessibility, and ready steps: `OnboardingViewModel`, views. |
| `NudgeCloudServices` | `FirebaseAnalyticsService` (collection off in the Info.plist until allowed, advertising consent always denied) and `FirebaseRemoteSettingsService`. The only package with third-party dependencies; it holds no logic. Event building, consent and scheduling live in `NudgeCore`'s `UsageReporter` and `AnalyticsPolicy`, fed by `SessionEngine.onLifecycleEvent`. |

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
