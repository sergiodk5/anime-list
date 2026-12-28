import Foundation
import Testing
@testable import AnimePlayer

struct ListImportTests {
    private let store = TrackingStore(fileURL: .temporaryDirectory.appending(path: "\(UUID().uuidString)/tracking.json"))

    @Test func newestChangeWinsAcrossLists() throws {
        try store.set([
            "episodeProgress": #"{"a":\#(record("a", "lastWatched", day: 5, episode: 9)),"b":\#(record("b", "lastWatched", day: 1, episode: 2))}"#,
            "hiddenAnime": #"["h1","c"]"#,
        ])

        try store.importBackup(backup("""
            "episodeProgress":{"a":\(record("a", "lastWatched", day: 3, episode: 4))},
            "completedAnime":{"b":\(record("b", "completedAt", day: 2))},
            "planToWatch":{"c":\(record("c", "addedAt", day: 1))},
            "hiddenAnime":["h2","a"]
            """))

        #expect(store.anime(in: .watching).map(\.currentEpisode) == [9])
        #expect(store.anime(in: .completed).map(\.id) == ["b"])
        #expect(store.anime(in: .planned).map(\.id) == ["c"])
        #expect(store.values(for: ["hiddenAnime"]) == ["hiddenAnime": #"["h1","h2"]"#])
    }

    @Test func listsMostRecentFirstWithEpisodeDetails() throws {
        try store.importBackup(backup("""
            "episodeProgress":{"old":\(record("old", "lastWatched", day: 1, episode: 1)),"new":\(record("new", "lastWatched", day: 2, episode: 3))},
            "animeMetadata":{"new":{"animeId":"new","totalEpisodes":12,"nextEpisode":{"episode":4,"airingAt":1800000000}},
                             "old":{"animeId":"old","totalEpisodes":null}}
            """))

        let watching = store.anime(in: .watching)
        #expect(watching.map(\.progressText) == ["Episode 3 of 12", "Episode 1 of ?"])
        #expect(watching.first?.nextEpisode?.number == 4)
        #expect(watching.first?.pageURL.absoluteString == "https://anichi.cz/watch/new/ep-3")
    }

    @Test func rejectsOtherFilesWithoutTouchingLists() throws {
        try store.set(["planToWatch": #"{"a":\#(record("a", "addedAt", day: 1))}"#])

        #expect(throws: ListImport.Failure.notABackup) { try store.importBackup(Data(#"{"name":"x"}"#.utf8)) }
        #expect(throws: ListImport.Failure.newerVersion) { try store.importBackup(backup("", version: 2)) }
        #expect(store.anime(in: .planned).map(\.pageURL.absoluteString) == ["https://anichi.cz/anime/a"])
    }

    private func record(_ id: String, _ dateField: String, day: Int, episode: Int? = nil) -> String {
        let progress = episode.map { #","currentEpisode":\#($0)"# } ?? ""
        return #"{"animeId":"\#(id)","animeTitle":"\#(id)","animeSlug":"\#(id)","\#(dateField)":"2026-12-0\#(day)T10:00:00.000Z"\#(progress)}"#
    }

    private func backup(_ data: String, version: Int = 1) -> Data {
        Data(#"{"format":"anime-list-backup","version":\#(version),"data":{\#(data)}}"#.utf8)
    }
}
