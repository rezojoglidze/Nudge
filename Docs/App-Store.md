# Publishing Nudge on the Mac App Store

The first release is free, with no In-App Purchases. Apple decides on approval; nothing here guarantees it.

## Before uploading

- [ ] Join the Apple Developer Program. The project's team (`YC9A76K73N`) is a free Personal Team, which can't
      upload. Then pick the paid team under Signing & Capabilities for both targets.
- [ ] Fill in the contact email and the retention period in `Privacy-Policy.md` and push it to `main`: the app and
      the listing link to it.
- [ ] Set the Google Analytics data retention to the same period.
- [ ] `Configuration/Prod/GoogleService-Info.plist` is present (without it the build ships with no statistics).
- [ ] Run the App Sandbox section of `QA-Checklist.md` on macOS 14 and the current macOS.

## App Store Connect

- [ ] New macOS app, bundle ID `com.joglika.nudge`, SKU `nudge-mac`, primary language English.
- [ ] Price: Free. Category: Utilities. Complete the age rating questionnaire.
- [ ] Privacy Policy URL: `https://github.com/rezojoglidze/Nudge/blob/main/Docs/Privacy-Policy.md`.
- [ ] Support URL: `https://github.com/rezojoglidze/Nudge/issues`.
- [ ] App Privacy, matching `NudgeApp/Resources/PrivacyInfo.xcprivacy`: Device ID, Product Interaction and Coarse
      Location, for Analytics, not linked to the user, not used for tracking.
- [ ] Screenshots: at least one, 16:10 (1280×800, 1440×900, 2560×1600 or 2880×1800).

## Listing draft

**Name** (30 max): Nudge. It may be taken; a fallback is "Nudge: Keep Mac Awake".

**Subtitle** (30 max): Keeps your Mac awake

**Keywords** (100 max): `keep awake,caffeine,mouse,pointer,jiggler,sleep,idle,menu bar,timer,presentation`

**Description**

> Nudge is a small menu bar app that keeps your Mac awake, and can gently move the pointer while you're away.
>
> • Keep your Mac, and optionally its display, from sleeping
> • Move the pointer on the interval you choose, then put it back
> • Only when idle: it stays still while you use the mouse, trackpad or keyboard
> • Run for a set time, until a time of day, or until you stop
> • Pause automatically on screen lock or low battery
> • Global shortcut, launch at login, light and dark, English and Georgian
>
> Moving the pointer needs Accessibility access. Keeping your Mac awake works without it. Nudge never reads your
> screen or what you type, and has no accounts.

## Review notes

> Nudge is a menu bar app with no Dock icon: after launch, click its icon in the menu bar. No account is needed.
>
> Purpose: it keeps the Mac awake during long tasks and presentations, using power assertions, and can also move
> the pointer slightly at an interval while the user is away.
>
> Accessibility: requested only to post mouse-moved events (the PostEvent privilege). Nudge never clicks, types,
> reads the screen or reads keystrokes; for idle detection it reads only the time since the last input. To test
> without granting it, choose "Awake" mode and press Start session.

## Upload

1. Raise `CURRENT_PROJECT_VERSION` for every upload after the first (both targets).
2. Xcode → scheme **Nudge** → Product → Archive → Distribute App → App Store Connect.
3. Test the build through TestFlight, then submit it for review.

## Review risks

- Guideline 2.4.5: some apps that post events have been rejected for using Accessibility for non-accessibility
  purposes. Other pointer movers are on the store. If rejected, the fallback is an Awake-only release, or
  distributing the full app outside the store.
- Guideline 1.1 / 5: the listing should not promise to fake presence in work or chat apps. The welcome screen
  says Nudge keeps "your status active"; consider softening it if a reviewer objects.
