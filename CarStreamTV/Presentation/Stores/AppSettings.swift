import Combine
import Foundation

/// The user's choices from the Settings screen, saved as they change.
@MainActor
final class AppSettings: ObservableObject {
    private enum Keys {
        static let defaultAspectFill = "carstreamtv.defaultAspectFill.v1"
        static let autoReconnectLive = "carstreamtv.autoReconnectLive.v1"
        static let avoidCarPlayDock = "carstreamtv.avoidCarPlayDock.v1"
        static let carPlayPriorityMode = "carstreamtv.carPlayPriorityMode.v1"
        static let liveBufferPreset = "carstreamtv.liveBufferPreset.v1"
        static let maxBitratePreset = "carstreamtv.maxBitratePreset.v1"
        static let appearance = "carstreamtv.appearance.v1"
        static let accent = "carstreamtv.accent.v1"
    }

    @Published var defaultAspectFill: Bool { didSet { defaults.set(defaultAspectFill, forKey: Keys.defaultAspectFill) } }
    @Published var autoReconnectLive: Bool { didSet { defaults.set(autoReconnectLive, forKey: Keys.autoReconnectLive) } }
    @Published var avoidCarPlayDock: Bool { didSet { defaults.set(avoidCarPlayDock, forKey: Keys.avoidCarPlayDock) } }
    @Published var carPlayPriorityMode: Bool { didSet { defaults.set(carPlayPriorityMode, forKey: Keys.carPlayPriorityMode) } }
    @Published var liveBufferPreset: LiveBufferPreset { didSet { defaults.set(liveBufferPreset.rawValue, forKey: Keys.liveBufferPreset) } }
    @Published var maxBitratePreset: MaxBitratePreset { didSet { defaults.set(maxBitratePreset.rawValue, forKey: Keys.maxBitratePreset) } }
    @Published var appearance: AppAppearance { didSet { defaults.set(appearance.rawValue, forKey: Keys.appearance) } }
    @Published var accent: AccentChoice { didSet { defaults.set(accent.rawValue, forKey: Keys.accent) } }

    private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
        defaultAspectFill = defaults.flag(Keys.defaultAspectFill)
        autoReconnectLive = defaults.flag(Keys.autoReconnectLive)
        avoidCarPlayDock = defaults.flag(Keys.avoidCarPlayDock)
        carPlayPriorityMode = defaults.flag(Keys.carPlayPriorityMode)
        liveBufferPreset = defaults.choice(Keys.liveBufferPreset, default: .balanced)
        maxBitratePreset = defaults.choice(Keys.maxBitratePreset, default: .auto)
        appearance = defaults.choice(Keys.appearance, default: .system)
        accent = defaults.choice(Keys.accent, default: .amber)
    }
}
