# Manual QA checklist

Behavior that unit tests can't cover because it needs real hardware, permissions, or system events.
Run on the oldest supported macOS (14) and the newest available. Test light and dark mode.

Reset to a first-launch state before starting:

```sh
defaults delete com.joglika.nudge          # preferences
tccutil reset Accessibility com.joglika.nudge
```

For **Nudge Dev** use `com.joglika.nudge.dev` instead. Its preferences and Accessibility permission are
separate from Nudge's, so it asks for access again.

## First launch and permissions

- [ ] Launching shows the menu bar icon and the welcome window, and no Dock icon.
- [ ] Welcome → Continue → Accessibility step. **Open System Settings** shows the system prompt (first time)
      and opens Privacy & Security → Accessibility with Nudge listed.
- [ ] Turning Nudge on brings the welcome window back to the front, showing "Access granted" within ~1 s.
- [ ] **Skip for Now** reaches the last step; **Get Started** closes the window; relaunching doesn't show it again.
- [ ] Closing the welcome window with the close button also counts as finished.
- [ ] With access off, opening the panel in Move or Both mode shows **Pointer access needed** and
      **Allow Access…** before you press anything. Starting from the global shortcut shows the same.
      Granting access returns to **Start session** within ~2 s (or immediately when the panel reopens).
- [ ] With access off, Start in **Awake** mode works.
- [ ] Revoke access during a running session: the next nudge pauses the session with **Needs access** in the
      header and **Access needed** on the dial; re-granting resumes it automatically.

## App Sandbox

Sandboxed preferences live in `~/Library/Containers/com.joglika.nudge` (`.dev` for Nudge Dev); remove it to start
fresh. Run these on macOS 14 and the current macOS before submitting.

- [ ] Allow Access adds Nudge to Accessibility, and the pointer moves once allowed. Note whether a relaunch is needed.
- [ ] Locking the screen still pauses a session; the global shortcut, launch at login and Keep Awake still work.
- [ ] Opening a second copy still shows the first copy's panel.
- [ ] Usage statistics reach Firebase DebugView (Nudge Dev), with no keychain `-34018` error in the console.
- [ ] Settings → About → Privacy Policy opens in the browser.

## Lifecycle

- [ ] First launch: the icon appears in the menu bar and the welcome window opens. No Dock icon.
- [ ] Finishing the welcome (Get Started) or closing it opens the panel under the icon with "Nudge stays in
      your menu bar…". Closing the panel or "Got it" retires the note; it never comes back.
- [ ] Closing Settings or the welcome window with the close button or ⌘W leaves Nudge running, with its icon,
      and a running session keeps running (check `pmset -g assertions` in Awake or Both).
- [ ] Clicking the icon opens the panel immediately; clicking it again, clicking elsewhere, Escape or ⌘W
      closes it. None of these quit Nudge.
- [ ] Opening Nudge from Finder, Spotlight or Launchpad while it runs shows its panel; there is still one
      icon. With the welcome still open, it brings the welcome back instead.
- [ ] Starting a second copy (`open -n`, or another build) leaves one copy, one icon, and shows the first copy's panel.
- [ ] Nudge Dev from Xcode: the console shows `[Analytics] settings_snapshot …` when statistics are on, then
      `screen_view` once per panel, Settings page or welcome step you actually see (not on re-renders),
      `session_started`, `session_paused`/`session_resumed`, `active_day` and `session_ended`. Changing a setting
      logs one `setting_changed` 2 seconds after the last change. The same events appear in Firebase DebugView.
- [ ] Nudge (Debug) from Xcode logs the same events but sends nothing (check with Little Snitch or `nettop -p <pid>`).
- [ ] With the Mac's region set to Germany, the switch starts off and nothing is logged until it's turned on. With
      the United States, it starts on. Turning it off logs "Analytics off" and stops events at once; the choice
      survives a relaunch.
- [ ] Release build with `Configuration/Prod/GoogleService-Info.plist`, launched with `-FIRDebugEnabled`: events
      appear in Firebase DebugView, and nothing (not even `first_open`) appears while the switch is off. Without
      the file the Usage statistics section is hidden.
- [ ] With `GoogleService-Info.plist`, setting `analytics_enabled` to false in Remote Config stops events after the
      next fetch (12 h in Nudge, every launch in Nudge Dev). Offline, the last fetched value still applies.
- [ ] Nudge and Nudge Dev run side by side: two icons, separate preferences and Accessibility permission, and the
      second one doesn't hand over to the first. Only the one that started first owns the default shortcut.
- [ ] Quit Nudge in the More menu and ⌘Q quit; assertions disappear from `pmset -g assertions`, the icon goes,
      and the global shortcut is free.
- [ ] Launch at login stays off until you turn it on; logging in with it on starts Nudge quietly in the menu bar.
- [ ] With the panel closed and no session, Activity Monitor shows ~0.0% CPU.

## Menu bar panel

- [ ] Clicking the icon opens the panel under it; clicking elsewhere closes it; the session keeps running.
- [ ] Return triggers the main button, except in the custom interval field, where it finishes editing.
      ⌘, opens Settings in front of other apps; ⌘Q quits while the panel is open.
- [ ] More (…) offers Settings…, Keyboard Shortcut… (opens Shortcuts), About Nudge (opens About), and Quit Nudge.
- [ ] Move, Awake and Both show only their own controls. Switching modes keeps the hidden values.
- [ ] The illustration shows the chosen path. Changing the style plays it once; replay plays it again; releasing
      the distance slider plays it once. The real pointer never moves. With Reduce Motion it shows the final
      frame and no replay button.
- [ ] Edit path opens the pattern picker, distance (hidden for Subtle, with the reason) and Test real pointer,
      which moves the pointer once and returns it; with access off the callout explains instead.
- [ ] Move every: presets and Custom…; Custom opens the seconds field (5–3600, invalid input explained), Done
      closes it and "Edit interval" reopens it. A preset hides both.
- [ ] Duration: presets, Custom length… (stepper 1 min–24 hr), Until a time… (time field), Until stopped.
- [ ] Only when idle hides and restores Start after, keeping its value. Keep display on appears in Awake and Both;
      turning it off leaves the Mac awake.
- [ ] With access off, a Move or Both setup shows the "Pointer access needed" callout and Allow Access…; "Use
      Awake instead" switches mode and Start works.
- [ ] While a session runs: the dial, a labeled clock (Next nudge in / Session ends in / Time remaining / Awake
      for), Session, Movement and Duration rows, Pause or Resume and Stop. Waiting shows "Waiting for idle"
      without a countdown. Automatic pauses name the reason. "Adjust session" edits path, interval, idle rules
      and display; mode and duration stay fixed.
- [ ] A timed session ends on "Session complete" with Start again and Back to setup; closing the panel returns
      to setup.
- [ ] Everything fits on a 13" MacBook at its default resolution and at "More Space". On a short display the
      setup scrolls and the action row stays visible.
- [ ] The main button uses the peach-to-rose-to-lilac gradient, slides it on hover and dips on press. Stop keeps
      its width when Pause becomes Resume.

## Movement

- [ ] Each style moves visibly as expected (Subtle is a one-point move) and returns exactly to its start.
- [ ] Pointer in a screen corner and at each edge: movement stays on screen.
- [ ] Two displays, including one to the left of or above the main display: movement stays on the
      pointer's display. Disconnecting a display mid-session causes no errors.
- [ ] Moving the mouse during a nudge stops it immediately; the pointer isn't pulled back.
- [ ] Holding a mouse button (dragging a window) when a nudge is due: no nudge happens.
- [ ] The mouse never feels stuck after a nudge (local event suppression is off).
- [ ] No clicks or keystrokes are ever generated (watch a text field and a Finder window).

## Idle detection

- [ ] With "Only when idle" on and the idle time at 30 s: keep using the Mac → status shows **Waiting**
      and no nudges happen. Stop touching it → the first nudge comes ~30 s after your last input.
- [ ] While idle, nudges continue at the interval; Nudge's own movement doesn't reset the wait.
- [ ] Typing alone (no pointer) counts as activity.
- [ ] Turning "Only when idle" off while waiting nudges right away.

## Keep awake

- [ ] Awake or Both mode: `pmset -g assertions` lists *Nudge is keeping your Mac awake*
      (PreventUserIdleSystemSleep, plus PreventUserIdleDisplaySleep if enabled).
- [ ] The assertions disappear on pause, stop, completion, and quit.
- [ ] Settings → Power won't allow both keep-awake options to be off, and says why.
- [ ] With a 1-minute display sleep setting, "Prevent display sleep" keeps the screen on.
- [ ] Apple menu → Sleep and closing the lid still sleep the Mac.

## Sessions, sleep, and wake

- [ ] A 15-minute session completes on time, posts a notification (if enabled), releases assertions,
      and shows **Done**; closing the panel returns to Ready.
- [ ] Pause for several minutes, then resume: the remaining time is unchanged.
- [ ] Sleep the Mac mid-session for longer than the interval and wake it: at most one nudge, no burst.
- [ ] Sleep past the end of a fixed-length session: it completes right after wake without nudging.
- [ ] "Until a time" set a few minutes ahead ends at that time even while paused.

## Automation

- [ ] Lock the screen (⌃⌘Q) with "Pause when locked" on → **Paused · Screen locked**; unlocking resumes.
- [ ] Manual pause, lock, unlock: stays paused.
- [ ] Fast user switching pauses and resumes like locking.
- [ ] On a laptop with "Pause on battery power": unplugging pauses, plugging in resumes.
- [ ] Low battery pause triggers at the chosen level, only while discharging.
- [ ] Launch at login: enabling registers the login item (and shows the approval hint if required);
      logging out and back in starts Nudge in the Ready state.
- [ ] "Remember last configuration" off: relaunch restores the default configuration.

## Global shortcut

- [ ] ⌃⌥⌘N starts, pauses, and resumes from any app, without opening the panel.
- [ ] Record a new shortcut in Settings → Shortcuts. Pressing the current shortcut while recording records it
      instead of toggling. Esc cancels; Delete removes it; a plain letter asks for a modifier.
- [ ] A shortcut owned by another app shows the conflict message and keeps the previous shortcut.
- [ ] Restore default appears only when the shortcut differs from ⌃⌥⌘N; Clear only when one is set. The Start
      button and the welcome window show the active shortcut.

## Appearance and accessibility

- [ ] System / Light / Dark apply to the panel, Settings, and the welcome window immediately.
- [ ] The app icon is the Orbit mark in Finder, the About page, the Settings sidebar and the panel header; it
      stays legible at 16 pt in Finder's list view.
- [ ] At 1× and 2×, the panel icon tile starts above the Move pill. In Settings, the brand and pane
      labels start in the same column. Theme checks sit beside captions, clear of their thumbnails.
- [ ] Onboarding’s ready illustration uses the selected idle glyph. With the countdown off, switching
      Cursor, Mouse and Dot keeps the status item width fixed. Check the orbit center in both path cards.
- [ ] Menu bar icon styles (Cursor, Mouse, Dot) change the icon in every state; Cursor is the Orbit template mark
      and tints correctly in light and dark menu bars and over a colorful wallpaper.
- [ ] Menu bar countdown (Next nudge, Session time) ticks without the menu bar item changing width.
- [ ] Settings: the window controls sit on the sidebar; ⌘1–⌘6 switch pages; the selection slides between items.
- [ ] VoiceOver reads the status, the meter ("Next nudge in, 42 seconds") without announcing every tick, the mode
      and pattern selectors and theme and icon tiles as pickers, every switch as a switch, and every symbol-only
      button. Keycaps read as words ("Control Option Command N").
- [ ] Full Keyboard Access: every control in the panel and Settings is reachable with Tab and shows a focus ring.
- [ ] Reduce Motion: no ring sweep, gradient slide, page rise, digit roll or path demonstration; changes apply
      instantly.
- [ ] Increase Contrast: hairlines, secondary text and selected segments and sidebar items become clearly visible.

## Languages

- [ ] Settings → General → Language switches between English and ქართული. The panel (open or reopened),
      Settings, the status item's VoiceOver label and the next notification change immediately, with no relaunch.
- [ ] The choice survives quitting and relaunching. With Georgian chosen, onboarding appears in Georgian.
- [ ] In Georgian, no label clips or overlaps: mode pills, pattern segments, pair tiles, the primary action
      with its shortcut, Stop, the sidebar, and the onboarding buttons. Check light and dark.
- [ ] "Ends at" times and durations follow the chosen language and the Mac's 12/24-hour setting.

## Performance

- [ ] Idle with the panel closed: Activity Monitor shows ~0.0% CPU and no wakeups beyond nudges.
- [ ] With the panel open and a session running: CPU stays low while the countdown ticks.
- [ ] Memory stays flat over a multi-hour session.
