import AVFoundation
import Combine
import OSLog

/// Plays channels, movies and episodes, on the phone and on the car screen.
@MainActor
final class StreamPlayerManager: ObservableObject {
    private static let logger = Logger(subsystem: "com.mostafa.CarStreamTV", category: "Player")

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
    private var didTryFallbackURL = false
    private var reconnectAttempts = 0
    private let maxReconnectAttempts = 3
    private var reconnectTask: Task<Void, Never>?
    private var lastSavedProgressTime: Date = .distantPast

    /// Set by the container. Takes a web page off the car screen before a stream starts there.
    var willStartPlayback: () -> Void = {}

    private let store: AppStore
    private let settings: AppSettings
    private let nowPlaying: NowPlayingCenter

    init(store: AppStore, settings: AppSettings, imageCache: ImageCache) {
        self.store = store
        self.settings = settings
        nowPlaying = NowPlayingCenter(imageCache: imageCache)
        videoGravity = settings.defaultAspectFill ? .resizeAspectFill : .resizeAspect
        player.allowsExternalPlayback = true
        player.usesExternalPlaybackWhileExternalScreenIsActive = false
        player.automaticallyWaitsToMinimizeStalling = true
        configureAudioSession()
        RemoteCommands.connect(to: self)
        observePlayerState()
    }

    // MARK: - Playback Controls

    func play(item: MediaItem, inQueue queue: [MediaItem]? = nil) {
        willStartPlayback()
        reconnectTask?.cancel()
        reconnectAttempts = 0
        didTryFallbackURL = false

        currentItem = item
        if let queue, !queue.isEmpty {
            self.queue = PlaybackQueue.window(around: item, in: queue)
        } else if !self.queue.contains(where: { $0.id == item.id }) {
            self.queue = [item]
        }

        currentEPG = store.currentProgram(for: item)
        upcomingEPG = store.epgByStreamID[item.streamID] ?? []

        let resumeAt = store.savedResumePosition(for: item)
        loadURL(item.streamURL, headers: item.customHeaders, resumeAt: resumeAt)

        store.recordWatchProgress(item: item, position: resumeAt ?? 0, duration: 0)
        updateNowPlayingInfo()

        if item.isLive {
            Task {
                let programs = await store.loadEPGIfNeeded(for: item)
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
            if let first = store.catalog.liveChannels.first {
                play(item: first, inQueue: Array(store.catalog.liveChannels.prefix(100)))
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
        nowPlaying.clear()
    }

    func nextItem() { move(by: 1) }

    func previousItem() { move(by: -1) }

    private func move(by offset: Int) {
        guard let currentItem, let target = PlaybackQueue.item(offset, from: currentItem, in: queue) else { return }
        play(item: target, inQueue: queue)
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

    /// Applies buffer and quality settings to the stream that is already playing.
    func applyPlaybackSettings() {
        guard let playerItem = player.currentItem, let currentItem else { return }
        configure(playerItem, isLive: currentItem.isLive)
    }

    private func configure(_ playerItem: AVPlayerItem, isLive: Bool) {
        let buffer = settings.liveBufferPreset.seconds
        playerItem.preferredForwardBufferDuration = isLive ? buffer : max(12, buffer)
        playerItem.preferredPeakBitRate = settings.maxBitratePreset.bitsPerSecond
        playerItem.canUseNetworkResourcesForLiveStreamingWhilePaused = true
    }

    // MARK: - Audio & Subtitle Tracks

    func selectAudioTrack(id: String) { selectTrack(id: id, for: .audible) }

    func selectSubtitleTrack(id: String) { selectTrack(id: id, for: .legible) }

    private func selectTrack(id: String, for characteristic: AVMediaCharacteristic) {
        guard let playerItem = player.currentItem else { return }
        Task {
            await MediaTracks.select(id: id, for: characteristic, in: playerItem)
            await refreshMediaTracks(for: playerItem)
        }
    }

    private func refreshMediaTracks(for playerItem: AVPlayerItem) async {
        audioTracks = await MediaTracks.options(for: .audible, in: playerItem)
        subtitleTracks = await MediaTracks.options(for: .legible, in: playerItem)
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
        configure(playerItem, isLive: currentItem?.isLive == true)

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
                guard let self, let playerItem else { return }
                switch newStatus {
                case .readyToPlay: self.start(playerItem, at: resumeAt)
                case .failed: self.handleItemFailure(playerItem.error)
                default: break
                }
            }
            .store(in: &itemCancellables)

        NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime, object: playerItem)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self, let item = self.currentItem else { return }
                if item.isLive && self.settings.autoReconnectLive {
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
                if self.currentItem?.isLive == true && self.settings.autoReconnectLive {
                    self.scheduleStallRecovery()
                }
            }
            .store(in: &itemCancellables)
    }

    private func start(_ playerItem: AVPlayerItem, at position: Double?) {
        reconnectAttempts = 0
        let duration = playerItem.duration.seconds
        if duration.isFinite, duration > 0 { durationSeconds = duration }
        if let position, position > 0 { seek(to: position) }
        Task {
            await refreshMediaTracks(for: playerItem)
            updateNowPlayingInfo()
        }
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
        _ = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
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

        if item.isLive && settings.autoReconnectLive && reconnectAttempts < maxReconnectAttempts {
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
            guard !Task.isCancelled, let self, self.status == .buffering, self.currentItem != nil else { return }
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
        store.recordWatchProgress(item: item, position: currentTimeSeconds, duration: durationSeconds)
    }

    // MARK: - Audio Session & CarPlay Remote Controls

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .moviePlayback, options: [.allowAirPlay])
            try session.setActive(true)
        } catch {
            Self.logger.error("Audio session failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func updateNowPlayingInfo() {
        guard let currentItem else { return }
        nowPlaying.show(NowPlayingSnapshot(
            item: currentItem,
            programTitle: currentEPG?.title,
            isPlaying: status == .playing,
            position: currentTimeSeconds,
            duration: durationSeconds
        ))
    }
}
