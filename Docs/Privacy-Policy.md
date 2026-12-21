# Nudge Privacy Policy

_Last updated: December 22, 2026_

Nudge is a macOS menu bar utility made by Rezo Joglidze ("I"). This policy explains what Nudge sends off your
Mac, why, and how to turn it off. Contact: **[contact email — to be added before release]**.

## What Nudge never collects

Nudge never sends what you type, where the pointer is, which apps or windows you use, your files, screenshots,
your name, your email address or your Mac's serial number. Idle detection reads only the time since your last
input, and it stays on the Mac. Nudge has no accounts. Your preferences stay on your Mac.

## Usage statistics (PostHog)

To learn how many people use Nudge and which features help, Nudge can send a small number of anonymous usage
events to PostHog, hosted in the EU (Frankfurt, Germany).

**What's sent:**

| Event | When | Details |
|---|---|---|
| `active_day` | At most once a day while a session runs | none beyond the context below |
| `session_started` | You start a session | mode, duration preset (custom values are just "custom"), interval preset, movement style, idle rule, display setting, local hour and weekday |
| `session_ended` | A session ends | why it ended, active minutes, number of nudges |
| `permission_blocked` | Pointer access was missing, at most once a day | whether it happened at start or during a session |
| `onboarding_completed` | You finish or close the welcome | whether Accessibility access was granted |
| `settings_snapshot` | At most once a week | your choices for language, theme, menu bar icon and countdown, launch at login, notifications, shortcut (default, custom or none) and automatic pauses |

Every event also carries: the Nudge version and build, the macOS version, Nudge's language and your Mac's
preferred language (language only), whether it's a laptop, the processor type, a random identifier created by
Nudge on your Mac, and an approximate country that PostHog derives from your IP address.

**Your choice:** turn usage statistics on or off at any time in **Settings → General → Usage statistics**.
Turning them off stops collection at once and deletes the random identifier. Nudge sends each event as soon
as it happens, so normally nothing is left waiting; only events recorded while you were offline may still be
delivered.

- In the European Economic Area, the United Kingdom and Switzerland, usage statistics are **off until you turn
  them on**, because storing an identifier on your device for analytics needs your consent there.
- Elsewhere they're **on by default**, and you can turn them off. The legal basis is my legitimate interest in
  understanding and improving Nudge, balanced by the minimal data and the switch.

Which rule applies is decided from the region in your Mac's settings, not from the network.

Debug builds never send usage statistics.

## Remote configuration (Firebase Remote Config)

Nudge asks Google's Firebase Remote Config, at most every 12 hours, for a few settings I can change without
a release, such as switching usage statistics off for everyone if something goes wrong. To answer, Google
receives a random Firebase installation ID created on your Mac, the app version and your IP address. Nudge
uses no other Firebase service: no Firebase Analytics, Crashlytics or advertising. Without a connection Nudge
uses the last values it received, or built-in defaults. This request is necessary for Nudge to apply those
settings, so it isn't tied to the usage statistics switch.

## Processors and transfers

- **PostHog, Inc.** processes usage statistics in its EU Cloud.
- **Google LLC** processes Remote Config requests and may do so outside your country, under its data
  processing terms and the EU Standard Contractual Clauses.

Neither receives anything else from Nudge, and no data is sold or used for advertising.

## Retention

Usage events are kept for up to 12 months in PostHog and then deleted. Firebase keeps Remote Config request
data according to Google's retention rules.

## Your rights

Depending on where you live, you can ask to access, correct or delete data about you, object to processing,
or complain to your data protection authority. Because statistics aren't linked to your identity, the
simplest way to stop and erase them is to turn the switch off, which deletes the identifier on your Mac. For
anything else, write to the contact above.

## Changes

If this policy changes, the new version is published with Nudge and in its repository, with a new date above.
