# AlbRadio — iOS app (Xcode project)

The AlbRadio iPhone and iPad app: the same station, design and features as
the AlbRadio Android app, rebuilt for iOS with Swift and SwiftUI.

- **Station:** AlbRadio (https://albphilly.com) — "PAK NOSTALGJI - SHUMË KUALITET"
- **Stream:** https://radio.albphilly.com/listen/albradio/radio.mp3
- **Now Playing:** https://radio.albphilly.com/api/nowplaying/albradio (AzuraCast, polled every 15 seconds)
- **Bundle ID:** com.albphilly.albradio (same as the Android app)
- **Version:** 1.0 (build 1) — first iOS release
- **Deployment target:** iOS 16.0, iPhone + iPad (universal)

## Features

- Main screen matching the Android app: dark #121212 background, the
  triangle logo, "AlbRadio", the tagline, "AlbPhilly.com", a large circular
  Play/Pause button (blue-to-red gradient when paused, green gradient when
  playing, pulsing ring while playing, spinner-only buffering), and a
  left-aligned "Tani jeni duke dëgjuar" label with the song in capitals.
- Live playback with AVPlayer, background audio (keeps playing when the
  app is in the background or the phone locks), resume after phone calls,
  and lock screen / Control Center controls (the station logo is shown
  there, never song art).
- Now Playing song from the AzuraCast API, updated every 15 seconds.
  API failures never change the player status.
- Apple CarPlay: an audio app with a Now Playing template.
- Home-screen widgets (WidgetKit, one extension, three sizes): small
  (play button + logo), medium (wide bar: logo, play button, song), large
  (logo, play button, station + song). Each widget lets you pick a dark
  background or no background when you add it. Tapping the play button
  toggles playback; tapping elsewhere opens the app.

## Project contents

| Path | What it is |
| --- | --- |
| `AlbRadio.xcodeproj` | The Xcode project. Open this in Xcode. |
| `AlbRadio/` | The app target: SwiftUI app, AVPlayer playback, Now Playing polling, CarPlay scene delegate, Info.plist, entitlements, Assets.xcassets (AppIcon + logo). |
| `AlbRadioWidget/` | The widget extension target: three WidgetKit widgets, AppIntent background configuration, toggle intent, Info.plist, entitlements. |
| `README.md` | This file. |

## How to open and publish (on a Mac)

You need a Mac with Xcode and an Apple Developer account ($99/year).
The project itself does not need the account — only signing and
publishing do.

1. Open `AlbRadio.xcodeproj` in Xcode.
2. Select the **AlbRadio** target, go to **Signing & Capabilities**,
   and select your Team (your Apple Developer account). Do the same
   for the **AlbRadioWidget** target.
3. **App Group:** both targets use the App Group
   `group.com.albphilly.albradio` (already in the entitlements). In
   Xcode, make sure the App Groups capability is enabled for both
   targets and that the group `group.com.albphilly.albradio` exists
   and is ticked for both. The widgets read the playback state and
   the song from this shared group.
4. **CarPlay:** the app has the `com.apple.developer.carplay-audio`
   entitlement. Before submitting, enable the **CarPlay audio**
   entitlement for the App ID `com.albphilly.albradio` in the
   Apple Developer account (Certificates, Identifiers & Profiles →
   Identifiers → the App ID → enable CarPlay, audio app). Without
   that, the CarPlay part will not work in the released app.
5. Build and run on your iPhone/iPad to test (play/pause, Now Playing,
   background playback, lock screen controls, CarPlay if you have a
   car that supports it, and the three widgets with both backgrounds).
6. To publish: **Product → Archive**, then **Distribute App → App Store
   Connect**. Fill in the App Store listing (the name is AlbRadio),
   then submit for review.

## Notes

- The app icon is the triangle logo on a solid #121212 background,
  matching the Android launcher icon.
- The widgets never play audio themselves — tapping the play button
  opens the app and toggles playback there.
- The stream and the Now Playing API are the same ones the Android
  app and the web player use.


## Cloud build from Android / Windows (no local Mac required)

This repository is prepared for Codemagic cloud macOS builds.

### Project preparation in this package
- A shared `AlbRadio` Xcode scheme is included for CI.
- The Xcode project duplicate object declarations have been removed.
- The minimum iOS deployment target is set to iOS 17.0. The widget uses
  `AppIntentConfiguration` and `AppIntentTimelineProvider`, which are the
  App Intents configurable-widget APIs introduced with iOS 17.
- `codemagic.yaml` includes an unsigned compile-check workflow and a separate
  signed App Store Connect upload workflow.

### 1. Put the project in GitHub
Create a **private** repository named `AlbRadio-iOS`. Upload the contents of
this package (the `AlbRadio` folder and `codemagic.yaml`) to the repository
root. Do not upload Apple API keys, certificates, passwords, or provisioning
profiles to GitHub.

### 2. Run the unsigned cloud build first
In Codemagic, add the GitHub repository, choose the iOS project, and scan the
repository root for `codemagic.yaml`. Run `ios-unsigned-check` first. This
workflow compiles the iOS app and widget on a hosted Mac without signing.

### 3. Configure Apple signing before the signed workflow
In Apple Developer / App Store Connect:
- Register the app identifier `com.albphilly.albradio`.
- Register the widget identifier `com.albphilly.albradio.AlbRadioWidget` if
  the portal requires it separately.
- Create the App Group `group.com.albphilly.albradio` and enable it for both
  identifiers.
- Confirm that Apple has granted the CarPlay Audio entitlement for the app.
  The app target currently requests `com.apple.developer.carplay-audio`.
- Create the AlbRadio app record in App Store Connect.

In App Store Connect > Users and Access > Integrations > App Store Connect API,
create a dedicated API key with App Manager access. In Codemagic, add the key
under Team integrations > Developer Portal and name the integration exactly
`AlbRadio ASC` (or change that name in `codemagic.yaml` to match your chosen
integration name).

In Codemagic Code signing identities, fetch/create the App Store distribution
certificate and App Store provisioning profiles for the app and widget
extension. The widget extension needs its own matching profile.

### 4. Upload a signed build
After signing resources and Apple capabilities are ready, run
`ios-app-store-upload`. It builds an IPA and uploads it to App Store Connect.
This workflow does not automatically submit the build to TestFlight beta
review or App Store review.

### Important
- The initial build number is 1. Increase the build number before every later
  upload; App Store Connect does not accept a duplicate build number for the
  same app version.
- Apple may need to approve CarPlay Audio entitlement access. If it is not
  granted, signing may fail until Apple approves it or the CarPlay feature is
  deliberately removed from the release.
- The project has not yet been compiled by Xcode in this environment. The
  first Codemagic unsigned workflow is the actual compile verification.
