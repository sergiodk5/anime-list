import Foundation

typealias JSONObject = [String: Any]

enum TrackedList: String, CaseIterable, Identifiable {
    case watching = "Watching"
    case planned = "Planned"
    case completed = "Completed"

    var id: Self { self }

    var storageKey: String {
        switch self {
        case .watching: "episodeProgress"
        case .planned: "planToWatch"
        case .completed: "completedAnime"
        }
    }

    var dateField: String {
        switch self {
        case .watching: "lastWatched"
        case .planned: "addedAt"
        case .completed: "completedAt"
        }
    }
}

struct TrackedAnime: Identifiable, Equatable {
    struct NextEpisode: Equatable {
        let number: Int
        let airsAt: Date
    }

    let id: String
    let title: String
    let slug: String
    let posterURL: URL?
    let currentEpisode: Int?
    let totalEpisodes: Int?
    let nextEpisode: NextEpisode?

    init?(record: JSONObject, metadata: JSONObject?) {
        guard let id = record["animeId"] as? String, let slug = record["animeSlug"] as? String else { return nil }
        self.id = id
        self.slug = slug
        title = record["animeTitle"] as? String ?? slug
        posterURL = (record["posterUrl"] as? String).flatMap(URL.init(string:))
        currentEpisode = record["currentEpisode"] as? Int
        totalEpisodes = metadata?["totalEpisodes"] as? Int ?? record["totalEpisodes"] as? Int
        if let next = metadata?["nextEpisode"] as? JSONObject,
           let number = next["episode"] as? Int,
           let airingAt = next["airingAt"] as? Double {
            nextEpisode = NextEpisode(number: number, airsAt: Date(timeIntervalSince1970: airingAt))
        } else {
            nextEpisode = nil
        }
    }

    var pageURL: URL {
        guard let currentEpisode else { return BrowserModel.home.appending(components: "anime", slug) }
        return BrowserModel.home.appending(components: "watch", slug, "ep-\(currentEpisode)")
    }

    var progressText: String? {
        currentEpisode.map { "Episode \($0) of \(totalEpisodes.map(String.init) ?? "?")" }
    }
}
