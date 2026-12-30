<div align="center">
  <img src="docs/images/icon.png" width="120" alt="CasaCarTV icon: a car in front of a TV screen">
  <h1>CasaCarTV</h1>
  <p><strong>Your own live TV, movies, series and websites on iPhone, with video on the CarPlay screen.</strong></p>
  <p>
    <img src="https://img.shields.io/badge/iOS-17%2B-1B2538" alt="iOS 17 or later">
    <img src="https://img.shields.io/badge/Swift-6-F05138" alt="Swift 6">
    <img src="https://img.shields.io/badge/UI-SwiftUI%20%2B%20CarPlay-1B2538" alt="SwiftUI and CarPlay">
    <img src="https://img.shields.io/badge/dependencies-none-2A7F62" alt="No dependencies">
  </p>
</div>

> [!WARNING]
> **Watch only while parked.** The app does not detect whether the car is moving and will not stop video for you.

<p align="center">
  <img src="docs/images/carplay.png" width="720" alt="CasaCarTV on the CarPlay screen with channel, web and playback buttons">
</p>

| Home | Home, dark | Live | Settings |
|:---:|:---:|:---:|:---:|
| <img src="docs/images/home-light.png" width="200" alt="Home in light mode"> | <img src="docs/images/home-dark.png" width="200" alt="Home in dark mode"> | <img src="docs/images/live-dark.png" width="200" alt="Live channels with category filters"> | <img src="docs/images/settings.png" width="200" alt="Settings with accent colors"> |

## What it does

**Watch**
- Plays M3U playlists (from a link or a file) and Xtream Codes accounts
- Live channels with what's on now, movies, and series with episodes
- Resume, favorites, watch history, audio and subtitle choice, and AirPlay

**In the car**
- Browse channels, favorites, your library and websites from the CarPlay screen
- Send a web page to the car, then type into it and control it from the phone
- Enlarge a web page's video to fill the screen

**On the phone**
- Home puts search, resume, your channels and websites on one page
- Home Screen widget with your last watched title and starred channels
- Light and dark modes, with five accent colors: amber, teal, coral, lime and blue

CasaCarTV is only a player. **It includes no channels or subscriptions**, apart from a few public test streams. Use sources you have the right to watch.

## Run it

You need a Mac with Xcode that supports Swift 6, and an iPhone or simulator on iOS 17 or later. CasaCarTV is developed with Xcode 27.3.

```bash
git clone https://github.com/MostafaElBadawy1/CasaCarTV.git
```

1. Open `CasaCarTV.xcodeproj` and choose the `CasaCarTV` scheme.
2. To run on a simulator, pick one and press **Run**.
3. To run on your own iPhone, first change these values in `Config/Shared.xcconfig` to yours:

| Setting | Change it to |
|---|---|
| `DEVELOPMENT_TEAM` | Your Apple team ID |
| `APP_BUNDLE_IDENTIFIER` | An app ID you own |
| `APP_GROUP_IDENTIFIER` | An App Group you own, starting with `group.` |

### CarPlay permission

Apple has to [grant the CarPlay permission](https://developer.apple.com/carplay/) to your app ID. Without it, signing for an iPhone fails. To run the phone app alone, remove `com.apple.developer.carplay-maps` from `CasaCarTV/Resources/CasaCarTV.entitlements`.

**Disconnect CarPlay before you press Run.** Replacing the app while the car is connected turns its CarPlay icon gray until you reconnect. If CarPlay still shows an old icon after you change it, restart the iPhone.

## Test it

```bash
xcodebuild test -project CasaCarTV.xcodeproj -scheme CasaCarTV -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

Use the name of any simulator you have. Code style is checked with [SwiftLint](https://github.com/realm/SwiftLint):

```bash
swiftlint
```

## How it's built

SwiftUI on the phone, UIKit and CarPlay templates in the car, AVFoundation for playback and WebKit for websites. There are no third-party packages.

```mermaid
flowchart TD
  P[Presentation<br>phone and CarPlay] --> D[Domain<br>models and rules]
  A[Data<br>servers, storage, player, web] --> D
  P --> A
  DI[DI<br>AppContainer] --> P
  DI --> A
  A -- names, pictures, progress --> W[Home Screen widget]
```

| Folder | Holds |
|---|---|
| `CasaCarTV/App` | Launch and the phone window |
| `CasaCarTV/Presentation` | Screens by feature, the CarPlay interface, navigation and stores |
| `CasaCarTV/Domain` | Models, rules and protocols, with no UI |
| `CasaCarTV/Data` | Servers, playlist parsing, storage, player and web page control |
| `CasaCarTV/DI` | `AppContainer`, which builds and connects shared objects |
| `CasaCarTV/DesignSystem` | `App*` components and styles |
| `Shared` | Colors, type, spacing, links and widget data, used by the app and the widget |
| `CasaCarTVWidget` | The Home Screen widget |
| `CasaCarTVTests` | Unit tests |

New files are picked up automatically, because the project uses synchronized folders.

### Things to know before changing code

- **Old names are kept on purpose.** The app was once called CarStreamTV. The app ID, App Group and saved-data names still say so, because changing them would lose saved playlists.
- **Never put stream links in the widget's data.** They can contain the playlist password. Xtream passwords are stored in the Keychain.
- **Plain HTTP is allowed** (`NSAllowsArbitraryLoads`), because many playlist servers don't support HTTPS.

## Limits

- **App Store:** the CarPlay permission it uses is meant for navigation apps. Expect review to reject video.
- **Protected services:** Netflix and similar sites block video inside other apps.
- **Not yet:** Arabic with right-to-left layout, and iPad layouts.

## Trademarks

CasaCarTV is a personal project. It is not affiliated with or endorsed by Apple, Real Madrid C.F., or any website or service it can open. Their names, logos and crests belong to their owners.
