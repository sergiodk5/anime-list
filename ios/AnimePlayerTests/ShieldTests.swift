import Foundation
import Testing
import WebKit
@testable import AnimePlayer

@MainActor
struct ShieldTests {
    @Test func bundledAdListCompiles() async throws {
        #expect(try await AdBlockRules.compile() != nil)
    }

    @Test func blocksPopupsAndPageJumps() async throws {
        let browser = try await open("<p>page</p>")
        _ = try await browser.webView.evaluateJavaScript("window.open('https://ads.example/pop'); 1")
        _ = try await browser.webView.evaluateJavaScript("location.href = 'https://ads.example/jump'; 1")

        try await waitUntil { browser.blockedCount == 2 }
        #expect(browser.blocked.map(\.kind) == [.redirect, .popup])
        #expect(browser.webView.url?.host() == "anichi.cz")
    }

    @Test func disarmsInvisibleLayerButKeepsVisibleOne() async throws {
        let layer = "position:fixed;inset:0;z-index:99999"
        let trapped = try await open("<button id='play' style='position:fixed;inset:0'>Play</button><div style='\(layer)'></div>")
        try await waitUntil { try await topElement(in: trapped) == "play" }

        let legitimate = try await open("<div id='menu' style='\(layer);background:#000'></div>")
        try await Task.sleep(for: .seconds(1))
        #expect(try await topElement(in: legitimate) == "menu")
    }

    private func open(_ body: String) async throws -> BrowserModel {
        let browser = BrowserModel(store: TrackingStore(fileURL: .temporaryDirectory.appending(path: UUID().uuidString)))
        browser.webView.frame = CGRect(x: 0, y: 0, width: 400, height: 800)
        browser.webView.loadHTMLString("<body>\(body)</body>", baseURL: BrowserModel.home)
        try await waitUntil { !browser.webView.isLoading }
        return browser
    }

    private func topElement(in browser: BrowserModel) async throws -> String? {
        try await browser.webView.evaluateJavaScript(
            "document.elementFromPoint(innerWidth / 2, innerHeight / 2)?.id ?? ''"
        ) as? String
    }
}
