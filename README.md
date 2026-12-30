# CarStream TV (iOS & Apple CarPlay)

A personal iOS + Apple CarPlay Xtream Codes & M3U IPTV streaming app built in Swift, SwiftUI, UIKit, AVFoundation, and CarPlay.

## Features

- **In-App CarPlay Video Canvas (`CPWindow` + `CPMapTemplate`)**:
  - Renders live and on-demand streams directly inside CarPlay's `CPWindow` via `AVPlayerLayer` (no AirPlay Video in Car required).
  - Auto-hiding navigation bar and 4 overlay controls: **Play/Pause**, **Previous Channel**, **Next Channel**, and **Aspect Fill / Fit**.
  - Auto-hiding glassmorphic OSD banner showing channel logo, `LIVE` badge, current EPG show title, and progress bar.
  - Full CarPlay browse UI (`CPTabBarTemplate` + paginated `CPListTemplate` + `CPSearchTemplate`) for **Live TV**, **Movies (VOD)**, **TV Series & Episodes**, **Favorites**, **Recently Watched**, and **Playlist Switching**.
  - Also supports CarPlay Template-Only mode (`didConnect interfaceController:`) with iOS 26.4+ `CPPlaybackConfiguration` & `CPNowPlayingTemplate`.
- **Full Xtream Codes API & M3U Support**:
  - Live TV categories & channels, Short EPG (with automatic Base64 decoding), Movies (VOD) with metadata, TV Series with Seasons & Episodes.
  - M3U / M3U8 URL import and local `.m3u`/`.m3u8` file import.
  - Built-in **Public HLS Demo Streams** for immediate testing without entering server credentials.
  - Keychain storage for Xtream passwords, local disk catalog caching for instant CarPlay startup, favorites, and VOD/episode resume positions.
- **iPhone Companion App**:
  - Full dark-mode SwiftUI interface synced live with CarPlay playback.
  - Native video player with AirPlay route picker, audio & subtitle track selector, EPG guide, and aspect fill/fit toggle.
  - Steering-wheel & dashboard media controls via `MPRemoteCommandCenter` and `MPNowPlayingInfoCenter`.

## Running in Xcode Simulator (with CarPlay Screen)

1. Open `CarStreamTV.xcodeproj` in Xcode.
2. Select an iPhone Simulator target and press **Run (⌘R)**.
3. In the Simulator menu bar, choose **I/O → External Displays → CarPlay**.
4. Open **CarStream TV** on the simulated CarPlay screen.
5. In the iPhone Simulator app, go to **Sources** to add your Xtream Codes account (or tap **Load Free Public HLS Demo Streams**).
6. Tap **Channels** on the CarPlay screen to browse and watch streams directly inside the CarPlay window!

## Deploying to a Physical iPhone & Car Head Unit

> **Important Apple Platform Note**
> Apple restricts CarPlay entitlements (`com.apple.developer.carplay-maps`, `com.apple.developer.carplay-audio`, and `com.apple.developer.carplay-video`) on physical iPhones.
> - **Xcode Simulator**: Works immediately without a paid account or approved CarPlay entitlement.
> - **Physical iPhone + Real Car**: To show the app on a real car's CarPlay screen, your Apple Developer provisioning profile must include the CarPlay entitlement approved by Apple (otherwise iOS runs the app on your iPhone normally, and CarPlay hides the app icon on the car head unit).
> - If you only want to run the iPhone companion app on a personal free Apple ID without CarPlay entitlements, remove `CarStreamTV/CarStreamTV.entitlements` from **Build Settings → Code Signing Entitlements** in Xcode.

## Safety Notice

Video playback on an in-car screen is intended **strictly while the vehicle is safely parked**. Never watch video while driving.
