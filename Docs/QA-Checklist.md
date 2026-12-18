# Manual QA checklist

Behavior that unit tests can't cover because it needs real hardware, permissions, or system events.
Run on the oldest supported macOS (14) and the newest available. Test light and dark mode.

Reset to a first-launch state before starting:

```sh
defaults delete com.joglika.nudge          # preferences
tccutil reset Accessibility com.joglika.nudge
```

## First launch and permissions

- [ ] Launching shows the menu bar icon and the welcome window, and no Dock icon.
- [ ] Welcome → Continue → Accessibility step. **Open System Settings** shows the system prompt (first time)
      and opens Privacy & Security → Accessibility with Nudge listed.
- [ ] Turning Nudge on brings the welcome window back to the front, showing "Access granted" within ~1 s.
- [ ] **Skip for Now** reaches the last step; **Get Started** closes the window; relaunching doesn't show it again.
- [ ] Closing the welcome window with the close button also counts as finished.
- [ ] With access off, Start in Move or Both mode shows **Needs access** and **Allow Access…**.
      Granting access returns to Ready within ~2 s (or immediately when the panel reopens).
- [ ] With access off, Start in **Awake** mode works.
- [ ] Revoke access during a running session: the next nudge pauses the session with **Needs access**;
      re-granting resumes it automatically.

## Menu bar panel

- [ ] Clicking the icon opens the panel under it; clicking elsewhere closes it; the session keeps running.
- [ ] Return triggers the main button; ⌘, opens Settings in front of other apps; ⌘Q quits.
- [ ] The countdown ticks once a second, exactly on second boundaries, with a smooth ring sweep.
- [ ] Interval presets and Custom work; the custom stepper stays within 5 s – 60 min.
- [ ] Duration presets, Custom (stepper), Until a time (time field), and Until stopped work.
- [ ] Duration and Mode are disabled during a session; interval, style, distance, and idle stay editable
      and apply to the next nudge.
- [ ] Distance is disabled for Subtle; movement controls are disabled in Awake mode.
- [ ] Preview moves the pointer once and returns it; with access off it asks for access.
- [ ] Everything fits on a 13" MacBook at its default resolution and at "More Space".
- [ ] macOS 26+: main and stop buttons show Liquid Glass with the teal tint.
      macOS 14–15: filled teal main button and soft stop button.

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
- [ ] Settings → Power won't allow both keep-awake options to be off.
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
- [ ] Restore Default works; the panel footer and the welcome window show the active shortcut.

## Appearance and accessibility

- [ ] System / Light / Dark apply to the panel, Settings, and the welcome window immediately.
- [ ] Menu bar icon styles (Cursor, Mouse, Dot) change the icon in every state.
- [ ] Menu bar countdown (Next nudge, Session time) ticks without the menu bar item changing width.
- [ ] VoiceOver reads the status, the countdown ("Next nudge, in 42 seconds"), the segmented controls as
      pickers, and every icon-only button.
- [ ] Full Keyboard Access: every control in the panel and Settings is reachable with Tab.
- [ ] Reduce Motion: no ring sweep, page slide, or digit roll; changes apply instantly.
- [ ] Increase Contrast: panel outlines become clearly visible.

## Performance

- [ ] Idle with the panel closed: Activity Monitor shows ~0.0% CPU and no wakeups beyond nudges.
- [ ] With the panel open and a session running: CPU stays low while the countdown ticks.
- [ ] Memory stays flat over a multi-hour session.
