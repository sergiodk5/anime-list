import Foundation

enum ListImport {
    enum Failure: LocalizedError {
        case notABackup
        case newerVersion

        var errorDescription: String? {
            switch self {
            case .notABackup: "This file isn't an Anime List export."
            case .newerVersion: "This file was made by a newer version of the extension. Update the app first."
            }
        }
    }

    private static let format = "anime-list-backup"
    private static let supportedVersion = 1
    private static let hiddenKey = "hiddenAnime"
    private static let metadataKey = "animeMetadata"

    static func readBackup(_ file: Data) throws -> JSONObject {
        guard let backup = try? JSONSerialization.jsonObject(with: file) as? JSONObject,
              backup["format"] as? String == format,
              let version = backup["version"] as? Int,
              let data = backup["data"] as? JSONObject
        else { throw Failure.notABackup }
        guard version <= supportedVersion else { throw Failure.newerVersion }
        return data
    }

    /// Keeps the most recently changed record when an anime is on both devices.
    static func merge(_ imported: JSONObject, into current: JSONObject) -> JSONObject {
        var newest: [String: (list: TrackedList, date: String, record: JSONObject)] = [:]
        for source in [current, imported] {
            for list in TrackedList.allCases {
                for (id, value) in source[list.storageKey] as? JSONObject ?? [:] {
                    guard let record = value as? JSONObject else { continue }
                    let date = record[list.dateField] as? String ?? ""
                    if let known = newest[id], known.date >= date { continue }
                    newest[id] = (list, date, record)
                }
            }
        }

        var merged: JSONObject = [:]
        for list in TrackedList.allCases {
            merged[list.storageKey] = newest.filter { $0.value.list == list }.mapValues(\.record)
        }

        let hidden = [current, imported].flatMap { $0[hiddenKey] as? [String] ?? [] }
        merged[hiddenKey] = Set(hidden).filter { newest[$0] == nil }.sorted()

        let importedMetadata = imported[metadataKey] as? JSONObject ?? [:]
        merged[metadataKey] = importedMetadata.merging(current[metadataKey] as? JSONObject ?? [:]) { _, current in current }
        return merged
    }

    static var mergedKeys: [String] {
        TrackedList.allCases.map(\.storageKey) + [hiddenKey, metadataKey]
    }
}
