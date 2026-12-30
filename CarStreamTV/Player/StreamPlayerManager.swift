import AVFoundation
import Combine
import MediaPlayer
import UIKit

enum PlaybackStatus: Equatable {
    case idle
    case loading
    case playing
    case paused
    case buffering
    case failed(String)

    var isActive: Bool {
        switch self {
        case .loading, .playing, .paused, .buffering: return true
        case .idle, .failed: return false
        }
    }

    var displayText: String {
        switch self {
        case .idle: return "Ready"
        case .loading: return "Connecting..."
        case .playing: return "Playing"
        case .paused: return "Paused"
        case .buffering: return "Buffering..."
        case .failed(let msg): return msg
        }
    }
}

struct MediaTrackOption: Identifiable, Hashable {
    let id: String
    let displayName: String
    let isSelected: Bool
    let isOffOption: Bool
}

@MainActor
final class StreamPlayerManager: ObservableObject {
    static let shared = StreamPlayerManager()

    let player = AVPlayer()

    @Published var currentItem: MediaItem?
    @Published var queue: [MediaItem] = []
    @Published var status: PlaybackStatus = .idle
    @Published var isMuted: Bool = false
    @Published var videoGravity: AVLayerVideoGravity = .resizeAspectFill
    @Published var currentTimeSeconds: Double = 0
    @Published var durationSeconds: Double = 0
    @Published var currentEPG: EPGProgram?
    @Published var upcomingEPG: [EPGProgram] = []
    @Published var audioTracks: [MediaTrackOption] = []
    @Published var subtitleTracks: [MediaTrackOption] = []

    private var itemCancellables = Set<AnyCancellable>()
    private var playerCancellables = Set<AnyCancellable>()
    private var timeObserverToken: Any?
    private var didTryFallbackURL = false
    private var reconnectAttempts = 0
    private let maxReconnectAttempts = 3
    private var reconnectTask: Task<Void, Never>?
    private var lastSavedProgressTime: Date = .distantPast

    init() {
        videoGravity = AppStore.shared.defaultAspectFill ? .resizeAspectFill : .resizeAspect
        player.allowsExternalPlayback = true
        player.usesExternalPlaybackWhileExternalScreenIsActive = false
        player.automaticallyWaitsToMinimizeStalling = true
        configureAudioSession()
        Self.configureRemoteCommands(manager: self)
        observePlayerState()
    }

    // MARK: - Playback Controls

    func play(item: MediaItem, inQueue queue: [MediaItem]? = nil) {
        // If a Web App was projected on CarPlay, return it cleanly to phone so IPTV takes over.
        if WebAppsManager.shared.isProjectedToCarPlay {
            WebAppsManager.shared.bringBackToPhone(pauseWebVideo: true)
        }

        reconnectTask?.cancel()
        reconnectAttempts = 0
        didTryFallbackURL = false

        currentItem = item
        if let queue, !queue.isEmpty {
            // Keep a bounded window around the selected item so large 20,000+ catalogs never bloat memory.
            if queue.count > 120, let idx = queue.firstIndex(where: { $0.id == item.id }) {
                let low = max(0, idx - 60)
                let high = min(queue.count, idx + 60)
                self.queue = Array(queue[low..<high])
            } else {
                self.queue = Array(queue.prefix(120))
                if !self.queue.contains(where: { $0.id == item.id }) {
                    self.queue.insert(item, at: 0)
                }
            }
        } else if self.queue.isEmpty || !self.queue.contains(where: { $0.id == item.id }) {
            self.queue = [item]
        }

        currentEPG = AppStore.shared.currentProgram(for: item)
        upcomingEPG = AppStore.shared.epgByStreamID[item.streamID] ?? []

        let resumeAt = AppStore.shared.savedResumePosition(for: item)
        loadURL(item.streamURL, headers: item.customHeaders, resumeAt: resumeAt)

        AppStore.shared.recordWatchProgress(item: item, position: resumeAt ?? 0, duration: 0)
        updateNowPlayingInfo()

        if item.isLive {
            Task {
                let programs = await AppStore.shared.loadEPGIfNeeded(for: item)
                guard self.currentItem?.id == item.id else { return }
                self.upcomingEPG = programs
                self.currentEPG = programs.first(where: { $0.isNowPlaying }) ?? programs.first
                self.updateNowPlayingInfo()
            }
        }
    }

    func togglePlayPause() {
        switch status {
        case .playing, .buffering, .loading:
            player.pause()
            status = .paused
        case .paused:
            player.play()
            status = .playing
        case .failed:
            if let item = currentItem {
                play(item: item, inQueue: queue)
            }
        case .idle:
            if let first = AppStore.shared.catalog.liveChannels.first {
                play(item: first, inQueue: Array(AppStore.shared.catalog.liveChannels.prefix(100)))
            }
        }
        updateNowPlayingInfo()
    }

    func pause() {
        player.pause()
        if status.isActive {
            status = .paused
        }
        updateNowPlayingInfo()
    }

    func resume() {
        guard currentItem != nil else { return }
        player.play()
        status = .playing
        updateNowPlayingInfo()
    }

    func stop() {
        reconnectTask?.cancel()
        itemCancellables.removeAll()
        saveCurrentProgressIfNeeded(force: true)
        player.pause()
        player.replaceCurrentItem(with: nil)
        currentItem = nil
        currentEPG = nil
        upcomingEPG = []
        status = .idle
        currentTimeSeconds = 0
        durationSeconds = 0
        audioTracks = []
        subtitleTracks = []
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    func nextItem() {
        guard let current = currentItem, !queue.isEmpty else { return }
        if let idx = queue.firstIndex(where: { $0.id == current.id }) {
            let nextIdx = (idx + 1) % queue.count
            play(item: queue[nextIdx], inQueue: queue)
        }
    }

    func previousItem() {
        guard let current = currentItem, !queue.isEmpty else { return }
        if let idx = queue.firstIndex(where: { $0.id == current.id }) {
            let prevIdx = (idx - 1 + queue.count) % queue.count
            play(item: queue[prevIdx], inQueue: queue)
        }
    }

    func seek(by deltaSeconds: Double) {
        guard let item = currentItem, !item.isLive else { return }
        let target = max(0, min(durationSeconds > 0 ? durationSeconds : .greatestFiniteMagnitude, currentTimeSeconds + deltaSeconds))
        seek(to: target)
    }

    func seek(to seconds: Double) {
        let cmTime = CMTime(seconds: seconds, preferredTimescale: 600)
        player.seek(to: cmTime, toleranceBefore: .zero, toleranceAfter: .zero)
        currentTimeSeconds = seconds
        updateNowPlayingInfo()
    }

    func toggleMute() {
        isMuted.toggle()
        player.isMuted = isMuted
    }

    func toggleAspectMode() {
        videoGravity = (videoGravity == .resizeAspectFill) ? .resizeAspect : .resizeAspectFill
    }

    func refreshLiveStream() {
        guard let item = currentItem else { return }
        play(item: item, inQueue: queue)
    }

    func applyPlaybackSettings() {
        guard let playerItem = player.currentItem, let item = currentItem else { return }
        playerItem.preferredForwardBufferDuration = item.isLive
            ? AppStore.shared.liveBufferPreset.seconds
            : max(12.0, AppStore.shared.liveBufferPreset.seconds)
        playerItem.preferredPeakBitRate = AppStore.shared.maxBitratePreset.bitsPerSecond
        playerItem.canUseNetworkResourcesForLiveStreamingWhilePaused = true
    }

    // MARK: - Audio & Subtitle Tracks

    func selectAudioTrack(id: String) {
        guard let playerItem = player.currentItem else { return }
        Task {
            guard let group = try? await playerItem.asset.loadMediaSelectionGroup(for: .audible) else { return }
            if let option = group.options.enumerated().first(where: { "\($0.offset)_\($0.element.displayName)" == id })?.element {
                playerItem.select(option, in: group)
                await refreshMediaTracks(for: playerItem)
            }
        }
    }

    func selectSubtitleTrack(id: String) {
        guard let playerItem = player.currentItem else { return }
        Task {
            guard let group = try? await playerItem.asset.loadMediaSelectionGroup(for: .legible) else { return }
            if id == "off" {
                playerItem.select(nil, in: group)
            } else if let option = group.options.enumerated().first(where: { "\($0.offset)_\($0.element.displayName)" == id })?.element {
                playerItem.select(option, in: group)
            }
            await refreshMediaTracks(for: playerItem)
        }
    }

    private func refreshMediaTracks(for playerItem: AVPlayerItem) async {
        var newAudio: [MediaTrackOption] = []
        if let group = try? await playerItem.asset.loadMediaSelectionGroup(for: .audible) {
            let selected = playerItem.currentMediaSelection.selectedMediaOption(in: group)
            newAudio = group.options.enumerated().map { idx, opt in
                MediaTrackOption(
                    id: "\(idx)_\(opt.displayName)",
                    displayName: opt.displayName,
                    isSelected: opt == selected,
                    isOffOption: false
                )
            }
        }

        var newSubs: [MediaTrackOption] = []
        if let group = try? await playerItem.asset.loadMediaSelectionGroup(for: .legible), !group.options.isEmpty {
            let selected = playerItem.currentMediaSelection.selectedMediaOption(in: group)
            newSubs.append(MediaTrackOption(id: "off", displayName: "Off", isSelected: selected == nil, isOffOption: true))
            newSubs.append(contentsOf: group.options.enumerated().map { idx, opt in
                MediaTrackOption(
                    id: "\(idx)_\(opt.displayName)",
                    displayName: opt.displayName,
                    isSelected: opt == selected,
                    isOffOption: false
                )
            })
        }

        audioTracks = newAudio
        subtitleTracks = newSubs
    }

    // MARK: - Internal AVPlayer Loading & Safe Main-Actor Observers

    private func loadURL(_ url: URL, headers: [String: String]?, resumeAt: Double?) {
        configureAudioSession()
        status = .loading
        currentTimeSeconds = resumeAt ?? 0
        durationSeconds = 0

        var options: [String: Any] = [:]
        if let headers, !headers.isEmpty {
            options["AVURLAssetHTTPHeaderFieldsKey"] = headers
        }

        let asset = AVURLAsset(url: url, options: options)
        let playerItem = AVPlayerItem(asset: asset)
        playerItem.preferredForwardBufferDuration = currentItem?.isLive == true
            ? AppStore.shared.liveBufferPreset.seconds
            : max(12.0, AppStore.shared.liveBufferPreset.seconds)
        playerItem.preferredPeakBitRate = AppStore.shared.maxBitratePreset.bitsPerSecond
        playerItem.canUseNetworkResourcesForLiveStreamingWhilePaused = true

        observeItem(playerItem, resumeAt: resumeAt)
        player.replaceCurrentItem(with: playerItem)
        player.isMuted = isMuted
        player.play()
    }

    private func observeItem(_ playerItem: AVPlayerItem, resumeAt: Double?) {
        itemCancellables.removeAll()

        // Using Combine publishers with `.receive(on: DispatchQueue.main)` avoids Swift 6
        // MainActor executor crashes when AVFoundation delivers KVO on background threads.
        playerItem.publisher(for: \.status, options: [.new])
            .receive(on: DispatchQueue.main)
            .sink { [weak self, weak playerItem] newStatus in
                guard let self, let item = playerItem else { return }
                switch newStatus {
                case .readyToPlay:
                    self.reconnectAttempts = 0
                    let dur = item.duration.seconds
                    if dur.isFinite && dur > 0 {
                        self.durationSeconds = dur
                    }
                    if let resumeAt, resumeAt > 0 {
                        self.seek(to: resumeAt)
                    }
                    Task { @MainActor in
                        await self.refreshMediaTracks(for: item)
                        self.updateNowPlayingInfo()
                    }

                case .failed:
                    self.handleItemFailure(item.error)

                case .unknown:
                    break
                @unknown default:
                    break
                }
            }
            .store(in: &itemCancellables)

        NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime, object: playerItem)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self, let item = self.currentItem else { return }
                if item.isLive && AppStore.shared.autoReconnectLive {
                    self.attemptLiveReconnect()
                } else if item.kind == .episode {
                    self.nextItem()
                } else {
                    self.status = .paused
                }
            }
            .store(in: &itemCancellables)

        NotificationCenter.default.publisher(for: .AVPlayerItemPlaybackStalled, object: playerItem)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.status = .buffering
                if self.currentItem?.isLive == true && AppStore.shared.autoReconnectLive {
                    self.scheduleStallRecovery()
                }
            }
            .store(in: &itemCancellables)
    }

    private func observePlayerState() {
        player.publisher(for: \.timeControlStatus, options: [.new])
            .receive(on: DispatchQueue.main)
            .sink { [weak self] controlStatus in
                guard let self, self.currentItem != nil else { return }
                switch controlStatus {
                case .playing:
                    self.status = .playing
                case .waitingToPlayAtSpecifiedRate:
                    if case .failed = self.status { return }
                    self.status = .buffering
                case .paused:
                    if case .loading = self.status { return }
                    if case .failed = self.status { return }
                    self.status = .paused
                @unknown default:
                    break
                }
                self.updateNowPlayingInfo()
            }
            .store(in: &playerCancellables)

        let interval = CMTime(seconds: 1.0, preferredTimescale: 600)
        timeObserverToken = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            let sec = time.seconds
            Task { @MainActor [weak self] in
                guard let self, let item = self.currentItem, !item.isLive else { return }
                if sec.isFinite && sec >= 0 {
                    self.currentTimeSeconds = sec
                    self.saveCurrentProgressIfNeeded(force: false)
                }
            }
        }
    }

    private func handleItemFailure(_ error: Error?) {
        guard let item = currentItem else { return }

        if !didTryFallbackURL, let fallback = item.fallbackStreamURL, fallback != item.streamURL {
            didTryFallbackURL = true
            loadURL(fallback, headers: item.customHeaders, resumeAt: nil)
            return
        }

        if item.isLive && AppStore.shared.autoReconnectLive && reconnectAttempts < maxReconnectAttempts {
            attemptLiveReconnect()
            return
        }

        let ext = item.containerExtension?.lowercased() ?? ""
        let hint: String
        if ext == "ts" || ext == "mkv" {
            hint = "Stream failed (\(ext.uppercased())). Try switching Live Format to HLS (.m3u8) in Playlist Settings."
        } else {
            hint = error?.localizedDescription ?? "Unable to play this stream."
        }
        status = .failed(hint)
    }

    private func attemptLiveReconnect() {
        guard let item = currentItem else { return }
        reconnectAttempts += 1
        status = .loading
        reconnectTask?.cancel()
        reconnectTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled, let self, self.currentItem?.id == item.id else { return }
            self.loadURL(item.streamURL, headers: item.customHeaders, resumeAt: nil)
        }
    }

    private func scheduleStallRecovery() {
        reconnectTask?.cancel()
        reconnectTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(8))
            guard !Task.isCancelled, let self, self.status == .buffering, let item = self.currentItem else { return }
            if self.reconnectAttempts < self.maxReconnectAttempts {
                self.attemptLiveReconnect()
            }
        }
    }

    private func saveCurrentProgressIfNeeded(force: Bool) {
        guard let item = currentItem, !item.isLive else { return }
        let now = Date()
        guard force || now.timeIntervalSince(lastSavedProgressTime) >= 10 else { return }
        lastSavedProgressTime = now
        AppStore.shared.recordWatchProgress(item: item, position: currentTimeSeconds, duration: durationSeconds)
    }

    // MARK: - Audio Session & CarPlay Remote Controls

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .moviePlayback, options: [.allowAirPlay])
            try session.setActive(true)
        } catch {
            // Ignore in headless environments
        }
    }

    /// Configured in a `nonisolated` static method so MediaPlayer's background-queue
    /// command callbacks never trigger Swift 6 MainActor executor assertions.
    nonisolated private static func configureRemoteCommands(manager: StreamPlayerManager) {
        let center = MPRemoteCommandCenter.shared()

        center.playCommand.isEnabled = true
        center.playCommand.addTarget { [weak manager] _ in
            Task { @MainActor in manager?.resume() }
            return .success
        }

        center.pauseCommand.isEnabled = true
        center.pauseCommand.addTarget { [weak manager] _ in
            Task { @MainActor in manager?.pause() }
            return .success
        }

        center.togglePlayPauseCommand.isEnabled = true
        center.togglePlayPauseCommand.addTarget { [weak manager] _ in
            Task { @MainActor in manager?.togglePlayPause() }
            return .success
        }

        center.nextTrackCommand.isEnabled = true
        center.nextTrackCommand.addTarget { [weak manager] _ in
            Task { @MainActor in manager?.nextItem() }
            return .success
        }

        center.previousTrackCommand.isEnabled = true
        center.previousTrackCommand.addTarget { [weak manager] _ in
            Task { @MainActor in manager?.previousItem() }
            return .success
        }
    }

    nonisolated private static func makeArtwork(from image: UIImage) -> MPMediaItemArtwork {
        MPMediaItemArtwork(boundsSize: image.size) { _ in image }
    }

    private func updateNowPlayingInfo() {
        guard let item = currentItem else { return }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: item.title,
            MPMediaItemPropertyArtist: currentEPG?.title ?? item.subtitle ?? item.categoryName,
            MPNowPlayingInfoPropertyIsLiveStream: item.isLive,
            MPNowPlayingInfoPropertyPlaybackRate: status == .playing ? 1.0 : 0.0
        ]
        if !item.isLive && durationSeconds > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = durationSeconds
            info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = currentTimeSeconds
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info

        if let logoURL = item.logoURL {
            let itemID = item.id
            Task {
                if let img = await ImageCache.shared.image(for: logoURL, targetSize: CGSize(width: 240, height: 240), scale: 2) {
                    guard self.currentItem?.id == itemID else { return }
                    var updated = MPNowPlayingInfoCenter.default().nowPlayingInfo ?? info
                    updated[MPMediaItemPropertyArtwork] = Self.makeArtwork(from: img)
                    MPNowPlayingInfoCenter.default().nowPlayingInfo = updated
                }
            }
        }
    }
}
