import Foundation
import Testing
import WebKit
@testable import AnimePlayer

@MainActor
struct TrackingTests {
    private let fileURL = URL.temporaryDirectory.appending(path: "With Space \(UUID().uuidString)/tracking.json")

    @Test func keepsListsAfterRestart() throws {
        let store = TrackingStore(fileURL: fileURL)
        try store.set(["planToWatch": "1", "hiddenAnime": "2"])
        try store.remove(["hiddenAnime"])

        let reopened = TrackingStore(fileURL: fileURL)
        #expect(reopened.values(for: ["planToWatch", "hiddenAnime"]) == ["planToWatch": "1"])
    }

    @Test func setsAsideAnUnreadableFile() throws {
        let folder = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("broken".utf8).write(to: fileURL)

        #expect(TrackingStore(fileURL: fileURL).foundUnreadableFile)
        let kept = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        #expect(try kept.map { try String(contentsOf: $0, encoding: .utf8) } == ["broken"])
    }

    @Test func tappingPlanOnACardSavesIt() async throws {
        let store = TrackingStore(fileURL: fileURL)
        let browser = BrowserModel(store: store)
        browser.webView.loadHTMLString("""
            <body><div id="list-items"><div class="item"><div class="ani poster"></div>
            <a class="name d-title" href="/anime/naruto-abc">Naruto</a></div></div></body>
            """, baseURL: BrowserModel.home)

        try await waitUntil { try await run("!!document.querySelector('.anime-list-plan-btn')", in: browser) }
        _ = try await run("document.querySelector('.anime-list-plan-btn').click(); true", in: browser)
        try await waitUntil { store.values(for: ["planToWatch"])["planToWatch"]?.contains("naruto-abc") == true }
    }

    private func run(_ script: String, in browser: BrowserModel) async throws -> Bool {
        try await browser.webView.evaluateJavaScript(script, contentWorld: BrowserModel.trackerWorld) as? Bool ?? false
    }
}
