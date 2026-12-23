# Design context

Handoff for anyone changing how Nudge looks. Read this before changing layout, color, type, or components.
Product behavior, copy meaning, and architecture stay as they are. The look can change.

Nudge is a native macOS menu bar utility. It gently moves the pointer on an interval, and can keep the Mac awake, only while the person is away. There is no Dock icon, no main window, and no accounts. The only network traffic is Firebase: anonymous usage statistics (with a switch in Settings → General) and Remote Config; see the README. English and Georgian, switched in Settings without relaunching. Every user-facing string goes through the module's `String.localized("…")` and its `Resources/Localizable.xcstrings`; keep Georgian copy short enough for pills, segments and buttons.

The design direction is **Orbit**: deep plum and graphite surfaces, a warm peach accent, rose and lilac highlights, and a plum "night sky" illustration with thin orbital contour lines that shows the pointer's path. The identity is a folded pointer with a crescent trail. The panel changes with the task: setup shows only the controls the selected mode uses, and a running session becomes a centered dial, a labeled clock, what the session is doing, Pause or Resume, and Stop.

## Surfaces

| Surface | Size | Host | Entry |
|---|---|---|---|
| Menu bar panel | 358 pt wide, 18 pt inset, 24 pt corners, height follows content up to the screen | `MenuBarPanelController`: one `NSStatusItem` and a borderless, non-activating panel 6 pt under the menu bar | Click the status item, open Nudge from Finder or Spotlight, or finish the first-run welcome |
| Settings | 680 × 560, sidebar 170 pt, pages scroll if they must | SwiftUI `Settings` scene; transparent title bar so the window controls sit on the sidebar (`SettingsWindowChrome`) | ⌘, or the gear in the panel, or the More menu |
| Onboarding | 500 × 580 | AppKit window, hidden title, transparent titlebar | First launch, until finished or closed |

On a short screen the panel's content scrolls (`HeightLimitedScroll`) while the action row stays pinned; the bottom edge fades while there's more.

## Where a design change lives

```
Packages/NudgeDesignSystem/     tokens, components, labels, tones, theme, menu bar glyphs
Packages/MenuBarFeature/Views/  panel layout only
Packages/SettingsFeature/       settings chrome and pages
Packages/OnboardingFeature/     welcome, permission, ready
NudgeApp/Resources/             AppIcon (Orbit, from Docs/Brand/Nudge.svg) and AccentColor
Docs/Brand/                     vector masters: app icon and menu bar template mark
Tools/SnapshotRenderer/         every screen and state, light and dark, plus a component gallery
```

Feature views import `NudgeDesignSystem` and `NudgeCore`. They never import each other or `NudgeServices`. Views are declarative. State and actions live on `@MainActor @Observable` view models. Do not put session logic in a view.

Colors, spacing, radii, font sizes, and motion in feature views come from tokens: `Palette`, `Spacing`, `Radius`, `Metrics`, `Typography`, `Motion`. Add a token instead of a one-off number. Animations go through `Motion.respecting(reduceMotion:_:)`.

macOS 26 APIs need `#if compiler(>=6.2)` and `if #available(macOS 26.0, *)`, with a macOS 14–15 fallback. Every SF Symbol must exist on macOS 14 (check `/System/Library/CoreServices/CoreGlyphs.bundle/Contents/Resources/name_availability.plist`). `DesignSystemTests` checks menu bar, movement and mode symbols.

## Tokens

**Color** (`Palette`, light / dark). Canvas `#FFF9FC` / `#251F2E`, drawn as a diagonal wash (`canvasGradient`, dark `#372841 → #241F30 → #211C2C`). Cards `#FFFFFF` / `#322A3C`. Accent `#923959` / `#FFC097`. Lilac `#704190` / `#C1A3FF` (waiting, alternating keycaps). Switch and slider track `#A24165` / `#FFA988`. Text on the gradient `#391727` / `#321C2A`. Primary text `#2F2038` / `#FFF8FF`, secondary `#6B536F` / `#C3B9CF`. Caution `#8E4805` / `#FFD096`, critical `#A7223A` / `#FFB0AE`. Pressable fills, hover (`nav`), segment rail and selected thumb are translucent plum or white washes. `line` hairlines strengthen under Increase Contrast, as does secondary text. Every text pair meets WCAG AA; the lowest is the light accent on the selected sidebar item at 5.3:1.

**Primary gradient** `Palette.action`: `#FFBC90 → #FFADC3 (56%) → #C8ACFF` dark, `#FFC39A → #FFB0BE → #CEBAFF` light. It is drawn 1.5× wider than the button and slides on hover.

**Orbit illustration** (`Palette.Orbit`): always the dark plum night sky, `#3C2E50 → #472F52 → #332748` with a `#9B58A3` bloom at the lower right, 18 tilted ellipses (peach `#FFC79F` near the center, lilac `#D4A4FF` outside, fading), a dashed route and a glowing `#FFC2A2` trail, a white folded pointer with a mint facet.

**Type** (system font). Brand 20 bold, sidebar brand 17 bold, page title 24 semibold, movement title 22 (26 in Settings), state title 20 semibold, labels 13, supporting text 12, primary action 14 semibold, pair values 14 medium, accent menu values 13 semibold, countdown 37 medium with monospaced digits. Changing numbers always use monospaced digits.

**Spacing** 2, 4, 8, 12, 16, 20, 24, 32. **Radius** 5 keycaps, 8 tools and sidebar items, 10 mode pills and segment tracks, 12 tiles, groups and actions, 16 the illustration and the meter. Panel rows are 40 pt, Settings rows 42 pt.

**Motion** (`Motion`). Press 140 ms, page change 166 ms, switch 180 ms spring, selection slide 200 ms, dependent row reveal 230 ms, gradient slide 460 ms, one pointer demonstration 1.08 s that then rests, countdown tick linear 1 s. Reduce Motion turns all of it off: the illustration shows its final frame and the replay button disappears.

## Components

| Component | Role |
|---|---|
| `PrimaryButtonStyle`, `SecondaryButtonStyle` | Gradient action; quieter companion. A destructive role turns red on hover. |
| `ToolButtonStyle`, `ToolMenuLabel` | 30 pt symbol buttons and menus in headers and on the illustration. |
| `TextActionButtonStyle`, `MicroButtonStyle`, `PressScaleButtonStyle` | Accent text actions; small filled row actions; press feedback for pills and tiles. |
| `OrbitSwitchStyle`, `ToggleRow` | The Orbit switch. VoiceOver sees a native switch; the label toggles too. |
| `ModePicker` | Move, Awake, Both as pills; the selected one inverts and the fill slides. VoiceOver sees a picker with the full names. |
| `SegmentedPicker`, `MovementStylePicker` | Recessed track with a sliding thumb. Patterns are tall, symbol over name, selected in the accent. |
| `OrbitCard`, `OrbitCaption`, `OrbitTrace`, `OrbitBackdrop`, `AwakeCard` | The movement illustration and its Awake counterpart. The trace plays once on change or replay and never moves the real pointer. |
| `DistanceSlider` | Native slider tinted with the track color, value beside it. |
| `PairTile`, `ValueMenu` | Menus that look like the design: a tile with caption and value, or an accent value with chevrons at the end of a row. |
| `Panel`, `PanelRow`, `PanelDivider`, `SectionHeader`, `Footnote`, `Callout` | Grouped rows, headings, supporting text, and tinted explanations with recovery actions. |
| `CountdownRing`, `StatusIndicator` | The live dial (97 pt, 5 pt stroke, a dot when empty) and the dot-and-word status. |
| `KeycapLabel`, `KeycapHero` | Small keycaps and the large tilted ones in Shortcuts. Both read as words to VoiceOver. |
| `BrandMark`, `AppIconView` | Icon plus "Nudge", optionally with a caption. |
| `HeightLimitedScroll` | Sizes to content until a limit, then scrolls. |

## Menu bar panel

Top to bottom: header (icon, "Nudge", status while a session exists, gear ⌘,, More menu with Settings…, Keyboard Shortcut…, About Nudge, Quit Nudge ⌘Q), content, then the pinned action row.

**Setup.** Mode pills. A callout if something blocks starting. For Move and Both: the illustration ("Pointer path", the style, what it travels, "Edit path ›"), the path editor when open (patterns, distance, Test real pointer), the Move every / Duration pair, the custom interval editor or "Edit interval" link, the custom length or end time editor, Only when idle and Start after. For Awake: the Awake card, Duration. Keep display on for Awake and Both. Primary: Start session with the global shortcut beside it.

**Live.** The dial and either a labeled clock ("Next nudge in", "Session ends in", "Time remaining", "Awake for") or a state title with what happens next ("Waiting for idle", "Paused", "Screen locked", "Battery low", "On battery power", "Access needed"). Then Session, Movement and Duration rows ("12:30 left", "Ends at 5:30 PM"). "Adjust session" reveals what still applies immediately: path, distance, interval, idle rules, display. Actions: Pause or Resume (or Allow Access…) and Stop at a fixed 38% width.

**Completed.** Check, "Session complete", what it did, "Back to setup", and Start again.

**First run.** After the welcome window, the panel opens once with an information callout: "Nudge stays in your menu bar. Click its icon anytime to manage your sessions." and "Got it". It retires when dismissed or when that panel closes, and never appears for people who onboarded before it existed.

**Closing.** A click elsewhere, Escape or ⌘W closes the panel; none of them quit Nudge or touch a session.

**Hidden, not disabled.** Stop without a session. Movement controls in Awake. Keep display on in Move. Start after while Only when idle is off. The seconds field unless Custom is chosen and being edited. The custom length or end time unless chosen. Distance for Subtle, replaced by an explanation. Test real pointer while access is missing. Hidden values are kept.

**Waiting has no countdown on purpose.** Nudge only re-checks idle time when the earliest possible moment arrives, so a ticking clock would jump back whenever the person keeps working. The meter says what it waits for and, in Both, that the Mac stays awake meanwhile.

**Return** triggers the primary action, except while the custom interval field is open, where it finishes editing.

## Settings

A persistent sidebar (brand, six destinations, ⌘1–⌘6) and a page with a 24 pt title (About leads with the app instead).

| Page | Contents |
|---|---|
| General | Language (English / ქართული segments, each named in its own language). When Nudge opens (Launch at login, approval row when required, Use last configuration). Notifications. Permissions: Accessibility with Allowed, or Allow Access… and a callout explaining the path and that Awake works without it. |
| Movement | Large illustration with Test real pointer (or Allow pointer access). Patterns. Distance (or why Subtle doesn't use it). Timing: Interval (seconds field only for Custom), Only when idle, Start after. Notes for Awake and running sessions. |
| Power | Session mode pills with what the mode does (locked while a session runs, with the reason). For Awake and Both: Keep Mac awake and Keep display on; one always stays on. Pause automatically: screen lock, battery power, low battery and its threshold (hidden when battery power already covers it). A live status callout. |
| Appearance | Theme tiles with text-free miniatures over an Orbit wallpaper, a menu bar preview with the chosen icon and countdown, icon tiles, the countdown segment. Changes apply immediately. |
| Shortcuts | The shortcut as tilted keycaps (a keyboard symbol when none), Change… / Record Shortcut…, Clear only when one is set, recording, invalid and conflict callouts, Restore default only when it differs, recording controls. |
| About | Large icon, name, "Version · Build" from the bundle, tagline, four privacy points, a Privacy Policy link, copyright. |

## Defaults the UI assumes

- Mode: Move & keep awake. Duration: Until stopped. Interval: 1 minute. Style: Subtle. Distance: 8 pt. Only when idle: on, after 1 minute.
- Keep Mac awake: on. Keep display on: off. At least one stays on; turning the display off in the panel always leaves the Mac awake.
- Pause when locked: on. Pause on low battery: on at 20%. Pause on battery: off. Notify on completion: on. Remember configuration: on.
- Theme: System. Menu bar icon: Cursor (the Orbit mark). Menu bar countdown: Off. Shortcut: ⌃⌥⌘N.
- Interval presets 15 s, 30 s, 1 min, 5 min, plus custom 5 s – 60 min. Duration presets 15 min – 4 hr, custom 1 min – 24 hr, until a time, until stopped.

## Behavior a redesign must not change

- The panel reports visibility through window occlusion. Nothing ticks while it is closed, except an enabled menu bar countdown. The illustration only draws frames during a demonstration while its window is visible.
- ⌘, opens Settings in front. ⌘Q quits. Return is the primary action.
- VoiceOver: status, the meter as one element that updates without announcing every tick, pickers for every custom selector, switches for every switch, labels for every symbol button, keycaps read as words.
- The menu bar image stays a template image with stable width.
- The illustration never moves the pointer. Test real pointer moves it once and asks for access if it's missing. Awake works without Accessibility.
- No new permissions, network use beyond usage statistics and Remote Config, or reading of what the person types.

## How to review

```sh
Scripts/snapshots.sh /tmp/nudge-snapshots       # English
Scripts/snapshots.sh /tmp/nudge-snapshots-ka ka # Georgian
```

That renders the panel in every setup and live state (including a compact screen), every Settings page plus variants (denied access, Subtle in Awake, running, battery rules, no and custom shortcut), every onboarding step, and the component gallery, in light and dark. Offscreen windows are inactive, so native sliders render their fill in gray there; check them in the running app. Menus, hover, focus rings, and the window controls over the sidebar also need the running app.

Manual checks that matter for a visual change are in `Docs/QA-Checklist.md` under "Menu bar panel" and "Appearance and accessibility".
