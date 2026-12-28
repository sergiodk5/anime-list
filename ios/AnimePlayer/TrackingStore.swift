import Foundation
import Observation

@Observable
final class TrackingStore {
    static let defaultURL = URL.applicationSupportDirectory.appending(path: "tracking.json")

    let foundUnreadableFile: Bool
    private let fileURL: URL
    private var items: [String: String]

    init(fileURL: URL = TrackingStore.defaultURL) {
        self.fileURL = fileURL
        guard FileManager.default.fileExists(atPath: fileURL.path(percentEncoded: false)) else {
            items = [:]
            foundUnreadableFile = false
            return
        }
        do {
            items = try JSONDecoder().decode([String: String].self, from: Data(contentsOf: fileURL))
            foundUnreadableFile = false
        } catch {
            items = [:]
            foundUnreadableFile = true
            let backup = fileURL.appendingPathExtension("unreadable-\(Int(Date.now.timeIntervalSince1970))")
            try? FileManager.default.moveItem(at: fileURL, to: backup)
        }
    }

    func values(for keys: [String]) -> [String: String] {
        items.filter { keys.contains($0.key) }
    }

    func set(_ newItems: [String: String]) throws {
        try save(items.merging(newItems) { _, new in new })
    }

    func remove(_ keys: [String]) throws {
        try save(items.filter { !keys.contains($0.key) })
    }

    func clear() throws {
        try save([:])
    }

    private func save(_ updated: [String: String]) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try JSONEncoder().encode(updated).write(to: fileURL, options: .atomic)
        items = updated
    }
}
