import Foundation

extension TrackingStore {
    func anime(in list: TrackedList) -> [TrackedAnime] {
        let stored = objects(for: [list.storageKey, "animeMetadata"])
        let metadata = stored["animeMetadata"] as? JSONObject ?? [:]
        let records = (stored[list.storageKey] as? JSONObject ?? [:]).values.compactMap { $0 as? JSONObject }
        return records
            .sorted { ($0[list.dateField] as? String ?? "") > ($1[list.dateField] as? String ?? "") }
            .compactMap { record in
                TrackedAnime(record: record, metadata: (record["animeId"] as? String).flatMap { metadata[$0] as? JSONObject })
            }
    }

    func importBackup(_ file: Data) throws {
        let merged = ListImport.merge(try ListImport.readBackup(file), into: objects(for: ListImport.mergedKeys))
        try set(merged.mapValues { value in
            String(decoding: try JSONSerialization.data(withJSONObject: value), as: UTF8.self)
        })
    }

    private func objects(for keys: [String]) -> JSONObject {
        values(for: keys).compactMapValues { try? JSONSerialization.jsonObject(with: Data($0.utf8)) }
    }
}
