import Foundation
import Combine

/// Protocol for video list and history persistence operations.
@MainActor
public protocol PersistenceServiceProtocol {
    var videos: [Video] { get }
    var localHistory: [HistoryEntry] { get }

    func addVideo(_ video: Video)
    func removeVideo(id: String)
    func addHistoryEntry(videoId: String, watchedDuration: TimeInterval)
    func clearHistory()
    func save() async throws
    func load() async throws
}

/// Service for persisting the video list and watch history to local JSON storage.
@MainActor
public final class PersistenceService: ObservableObject, PersistenceServiceProtocol {
    public static let shared = PersistenceService()

    /// Published video list for SwiftUI binding
    @Published public private(set) var videos: [Video] = []

    /// Published history for SwiftUI binding
    @Published public private(set) var localHistory: [HistoryEntry] = []

    private var persistedData = PersistedVideoList.empty
    private var saveTask: Task<Void, Never>?
    private let debounceInterval: TimeInterval = 1.0 // 1 second debounce

    /// Storage file path
    private var storageURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let tubePodDir = appSupport.appendingPathComponent("TubePod", isDirectory: true)
        return tubePodDir.appendingPathComponent("videos.json")
    }

    private init() {
        Task {
            try? await load()
        }
    }

    // MARK: - PersistenceServiceProtocol

    /// Add a video to the persisted list
    public func addVideo(_ video: Video) {
        persistedData.addVideo(video)
        videos = persistedData.videos
        scheduleSave()
    }

    /// Remove a video by ID
    public func removeVideo(id: String) {
        persistedData.removeVideo(id: id)
        videos = persistedData.videos
        scheduleSave()
    }

    /// Add a history entry for a watched video
    public func addHistoryEntry(videoId: String, watchedDuration: TimeInterval) {
        let entry = HistoryEntry(
            videoId: videoId,
            watchedAt: Date(),
            watchedDuration: watchedDuration
        )
        persistedData.addHistoryEntry(entry)
        localHistory = persistedData.localHistory
        scheduleSave()
    }

    /// Clear all history entries
    public func clearHistory() {
        persistedData.clearHistory()
        localHistory = persistedData.localHistory
        scheduleSave()
    }

    /// Save data to disk
    public func save() async throws {
        let url = storageURL

        // Ensure directory exists
        let directory = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        // Encode and write
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        let data = try encoder.encode(persistedData)
        try data.write(to: url, options: .atomic)
    }

    /// Load data from disk
    public func load() async throws {
        let url = storageURL

        guard FileManager.default.fileExists(atPath: url.path) else {
            // No file yet, start with empty data
            persistedData = .empty
            videos = []
            localHistory = []
            return
        }

        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        persistedData = try decoder.decode(PersistedVideoList.self, from: data)
        videos = persistedData.videos
        localHistory = persistedData.localHistory

        // Migrate if needed
        if persistedData.version < 1 {
            // Future: handle migrations
            persistedData.version = 1
            scheduleSave()
        }
    }

    // MARK: - Helpers

    /// Get video by ID from persisted list
    public func video(withId id: String) -> Video? {
        persistedData.video(withId: id)
    }

    /// Get recent history entries
    public var recentHistory: [HistoryEntry] {
        persistedData.recentHistory
    }

    // MARK: - Private

    /// Schedule a debounced save operation
    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(debounceInterval * 1_000_000_000))
            guard !Task.isCancelled else { return }
            try? await save()
        }
    }
}
