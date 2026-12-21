# Nudge Privacy Policy

_Last updated: December 22, 2026_

Nudge is a macOS menu bar utility made by Rezo Joglidze ("I"). This policy explains what Nudge sends off your
Mac, why, and how to turn it off. Contact: **[contact email — to be added before release]**.

## What Nudge never collects

Nudge never sends what you type, where the pointer is, which apps or windows you use, your files, screenshots,
your name, your email address or your Mac's serial number. Idle detection reads only the time since your last
input, and it stays on the Mac. Nudge has no accounts. Your preferences stay on your Mac.

## Usage statistics (Google Analytics for Firebase)

To learn how many people use Nudge and which features help, Nudge can send a small number of anonymous usage
events to Google Analytics for Firebase.

**Events Nudge sends:**

| Event | When | Details |
|---|---|---|
| `active_day` | At most once a day while a session runs | none beyond the context below |
| `session_started` | You start a session | mode, duration preset (custom values are just "custom"), interval preset, movement style, idle rule, display setting, local hour and weekday |
| `session_ended` | A session ends | why it ended, active minutes, number of nudges |
| `permission_blocked` | Pointer access was missing, at most once a day | whether it happened at start or during a session |
| `onboarding_completed` | You finish or close the welcome | whether Accessibility access was granted |
| `screen_view` | You see a screen of the menu bar panel, Settings or the welcome | which screen, such as `settings_power` |
| `session_paused` / `session_resumed` | A session pauses or resumes | why: you, screen lock, low battery, battery power or missing access |
| `setting_changed` | You change a setting and leave it for 2 seconds | which setting and its new value, such as the theme or the interval preset |
| `settings_snapshot` | At most once a week | your choices for language, theme, menu bar icon and countdown, launch at login, notifications, shortcut (default, custom or none) and automatic pauses |

Every event also carries Nudge's language, whether the Mac is a laptop, and the processor type.

**What Firebase adds on its own:** a random app instance ID created on your Mac, the Nudge and macOS versions,
the Mac model, your Mac's language, an approximate location (country, region and city) that Google derives from
your IP address, and Firebase's automatic events: first open, app sessions, engagement time, and app and macOS
updates. Google doesn't keep the IP address itself. Advertising storage, ad personalization and the advertising
identifier are always off.

**Your choice:** turn usage statistics on or off at any time in **Settings → General → Usage statistics**.
Turning them off stops collection at once and resets the app instance ID, deleting analytics data stored on
your Mac.

- In the European Economic Area, the United Kingdom and Switzerland, usage statistics are **off until you turn
  them on**, because storing an identifier on your device for analytics needs your consent there.
- Elsewhere they're **on by default**, and you can turn them off. The legal basis is my legitimate interest in
  understanding and improving Nudge, balanced by the minimal data and the switch.

Which rule applies is decided from the region in your Mac's settings, not from the network. Until Nudge has
decided, Firebase collects nothing. Developer builds send only to a separate test project, never to Nudge's own statistics.

## Remote configuration (Firebase Remote Config)

Nudge asks Firebase Remote Config, at most every 12 hours, for a few settings I can change without a release,
such as switching usage statistics off for everyone if something goes wrong. To answer, Google receives a random
Firebase installation ID created on your Mac, the app version and your IP address. Without a connection Nudge
uses the last values it received, or built-in defaults. This request is necessary for Nudge to apply those
settings, so it isn't tied to the usage statistics switch. Nudge uses no other Firebase service.

## Processors and transfers

**Google LLC** processes usage statistics and Remote Config requests, mostly in the United States, under the
Google Analytics and Firebase data processing terms and the EU Standard Contractual Clauses. Data isn't sold,
shared with other companies by Nudge, or used for advertising.

## Retention

Usage events are kept for the Google Analytics data retention period set for Nudge
(**[2 or 14 months — to be confirmed before release]**) and then deleted. Firebase keeps Remote Config request
data according to Google's retention rules.

## Your rights

Depending on where you live, you can ask to access, correct or delete data about you, object to processing,
or complain to your data protection authority. Because statistics aren't linked to your identity, the simplest
way to stop them is to turn the switch off, which also resets the identifier on your Mac. For anything else,
write to the contact above.

## Changes

If this policy changes, the new version is published with Nudge and in its repository, with a new date above.
