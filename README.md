# CasaCarTV

Live TV, movies, series and websites on iPhone, with video on the CarPlay screen.

**Watch only while parked.** The app does not detect whether the car is moving.

## Run it

1. Open `CasaCarTV.xcodeproj` and choose the `CasaCarTV` scheme. It is the only one.
2. Pick your iPhone or a simulator and press Run.

The CarPlay permission belongs to the app ID `com.mostafa.CarStreamTV.CarPlay` in `Config/Shared.xcconfig`. Changing the ID removes the app from CarPlay and hides saved playlists. The old name `CarStreamTV` also stays in the App Group and in the names of saved data, for the same reason.

**Disconnect CarPlay before you press Run.** If the app is replaced while the car is connected, its CarPlay icon turns gray and stops opening until you reconnect.

## Test it

```bash
xcodebuild test -project CasaCarTV.xcodeproj -scheme CasaCarTV -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

```bash
swiftlint
```

## Where things live

| Folder | Holds |
|---|---|
| `App` | Launch and the phone window |
| `Presentation` | Screens by feature, the CarPlay interface, navigation and stores |
| `Domain` | Models, rules and protocols, with no UI |
| `Data` | Server, playlist parsing, storage, player and web page control |
| `DI` | `AppContainer`, which builds and connects shared objects |
| `DesignSystem` | `App*` components and styles |
| `Resources` | Info.plist, permissions and icon |

Beside the app folder:

| Folder | Holds |
|---|---|
| `Shared` | Colors, type, spacing, links and saved widget data, used by the app and the widget |
| `CasaCarTVWidget` | The Home Screen widget |

The app writes the widget's data to the App Group `group.com.mostafa.CarStreamTV`. Never put stream links there: they contain the playlist password.

New files are picked up automatically; the project uses synchronized folders.

## Limits

- CarPlay's navigation permission is meant for maps. Expect App Store review to reject video.
- Netflix and similar services block video inside other apps.
- `NSAllowsArbitraryLoads` is on because many playlist servers use plain HTTP.
