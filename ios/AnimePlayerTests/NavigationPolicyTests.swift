import Foundation
import Testing
@testable import AnimePlayer

struct NavigationPolicyTests {
    @Test(arguments: [
        ("https://anichi.cz/watch/one-piece-odmau/ep-1", true),
        ("https://www.anichi.to/", true),
        ("https://anichi.cz.ads.example/", false),
        ("https://notanichi.cz/", false),
        ("http://anichi.cz/", false),
    ])
    func recognisesAnichi(address: String, expected: Bool) {
        #expect(NavigationPolicy.isAnichi(URL(string: address)!) == expected)
    }

    @Test func keepsThePageOnAnichi() {
        #expect(decide("https://ads.example/", .mainFrame) == .block)
        #expect(decide("https://anichi.cz/", .mainFrame) == .allow)
    }

    @Test func letsEmbeddedPlayersLoadButNotLaunchApps() {
        #expect(decide("https://player.example/", .subframe) == .allow)
        #expect(decide("itms-apps://apps.apple.com/", .subframe) == .block)
    }

    @Test func opensOnlyTappedAnichiLinksFromNewWindows() {
        #expect(decide("https://anichi.cz/", .newWindow, isLinkTap: true) == .openInPlace)
        #expect(decide("https://anichi.cz/", .newWindow) == .block)
        #expect(decide("https://ads.example/", .newWindow, isLinkTap: true) == .block)
    }

    private func decide(
        _ address: String,
        _ target: NavigationPolicy.Target,
        isLinkTap: Bool = false
    ) -> NavigationPolicy.Decision {
        NavigationPolicy.decide(url: URL(string: address)!, target: target, isLinkTap: isLinkTap)
    }
}
