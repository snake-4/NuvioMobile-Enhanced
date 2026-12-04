import Foundation
import GoogleCast

final class NuvioCastManager {
    static let shared = NuvioCastManager()

    private var loadedSession: GCKCastSession?
    private var loadedURL: String?
    private var lastPositionMs: Int64 = 0
    private var lastDurationMs: Int64 = 0
    private var lastIsPlaying = false

    private init() {}

    func start() {
        guard !GCKCastContext.isSharedInstanceInitialized() else { return }
        let criteria = GCKDiscoveryCriteria(applicationID: kGCKDefaultMediaReceiverApplicationID)
        let options = GCKCastOptions(discoveryCriteria: criteria)
        options.suspendSessionsWhenBackgrounded = false
        options.stopReceiverApplicationWhenEndingSession = true
        options.startDiscoveryAfterFirstTapOnCastButton = false
        GCKCastContext.setSharedInstanceWith(options)
    }

    var isCastAvailable: Bool {
        GCKCastContext.isSharedInstanceInitialized()
    }

    var isCasting: Bool {
        currentSession?.connectionState == .connected
    }

    var deviceName: String? {
        guard isCasting else { return nil }
        return currentSession?.device.friendlyName
    }

    var isPlaying: Bool {
        guard let status = remoteClient?.mediaStatus else { return lastIsPlaying }
        let playing = status.playerState == .playing || status.playerState == .buffering
        lastIsPlaying = playing
        return playing
    }

    var isLoading: Bool {
        guard let status = remoteClient?.mediaStatus else { return isCasting }
        return status.playerState == .buffering
    }

    var isEnded: Bool {
        remoteClient?.mediaStatus?.idleReason == .finished
    }

    var positionMs: Int64 {
        guard let client = remoteClient else { return lastPositionMs }
        let position = client.approximateStreamPosition()
        guard position.isFinite, position >= 0 else { return lastPositionMs }
        lastPositionMs = Int64(position * 1000)
        return lastPositionMs
    }

    var durationMs: Int64 {
        guard let duration = remoteClient?.mediaStatus?.mediaInformation?.streamDuration else {
            return lastDurationMs
        }
        lastDurationMs = Int64(max(duration, 0) * 1000)
        return lastDurationMs
    }

    var volume: Float {
        currentSession?.currentDeviceVolume ?? 1
    }

    var isMuted: Bool {
        currentSession?.currentDeviceMuted ?? false
    }

    func showCastDialog() {
        onMain {
            guard GCKCastContext.isSharedInstanceInitialized() else { return }
            let context = GCKCastContext.sharedInstance()
            context.discoveryManager.startDiscovery()
            context.presentCastDialog()
        }
    }

    func loadMedia(
        url: String,
        contentType: String,
        title: String,
        subtitle: String?,
        artworkUrl: String?,
        positionMs: Int64
    ) {
        onMain {
            guard let session = self.currentSession,
                  let client = session.remoteMediaClient,
                  let contentURL = URL(string: url),
                  self.loadedSession !== session || self.loadedURL != url
            else { return }

            let metadata = GCKMediaMetadata(metadataType: .movie)
            if !title.isEmpty {
                metadata.setString(title, forKey: kGCKMetadataKeyTitle)
            }
            if let subtitle, !subtitle.isEmpty {
                metadata.setString(subtitle, forKey: kGCKMetadataKeySubtitle)
            }
            if let artworkUrl, let imageURL = URL(string: artworkUrl), imageURL.scheme != nil {
                metadata.addImage(GCKImage(url: imageURL, width: 0, height: 0))
            }

            let mediaBuilder = GCKMediaInformationBuilder(contentURL: contentURL)
            mediaBuilder.streamType = .buffered
            mediaBuilder.contentType = contentType
            mediaBuilder.metadata = metadata

            let loadOptions = GCKMediaLoadOptions()
            loadOptions.autoplay = true
            loadOptions.playPosition = TimeInterval(max(positionMs, 0)) / 1000
            self.lastPositionMs = max(positionMs, 0)
            self.lastDurationMs = 0
            self.lastIsPlaying = true
            self.loadedSession = session
            self.loadedURL = url
            client.loadMedia(mediaBuilder.build(), with: loadOptions)
        }
    }

    func play() {
        onMain { self.remoteClient?.play() }
    }

    func pause() {
        onMain { self.remoteClient?.pause() }
    }

    func seekTo(positionMs: Int64) {
        onMain {
            let options = GCKMediaSeekOptions()
            options.interval = TimeInterval(max(positionMs, 0)) / 1000
            self.remoteClient?.seek(with: options)
        }
    }

    func setPlaybackSpeed(_ speed: Float) {
        onMain { self.remoteClient?.setPlaybackRate(speed) }
    }

    func setVolume(_ volume: Float) {
        onMain { self.currentSession?.setDeviceVolume(volume) }
    }

    func setMuted(_ muted: Bool) {
        onMain { self.currentSession?.setDeviceMuted(muted) }
    }

    private var currentSession: GCKCastSession? {
        guard GCKCastContext.isSharedInstanceInitialized() else { return nil }
        return GCKCastContext.sharedInstance().sessionManager.currentCastSession
    }

    private var remoteClient: GCKRemoteMediaClient? {
        currentSession?.remoteMediaClient
    }

    private func onMain(_ block: @escaping () -> Void) {
        if Thread.isMainThread {
            block()
        } else {
            DispatchQueue.main.async(execute: block)
        }
    }
}
