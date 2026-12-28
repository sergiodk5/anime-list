import Foundation
import WebKit

enum AdBlockRules {
    static func compile() async throws -> WKContentRuleList? {
        try await WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: "ad-domains",
            encodedContentRuleList: encode(domains: bundledDomains())
        )
    }

    static func bundledDomains() throws -> [String] {
        guard let url = Bundle.main.url(forResource: "ad-domains", withExtension: "txt") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try String(contentsOf: url, encoding: .utf8)
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    static func encode(domains: [String]) throws -> String {
        let rules = domains.map { domain in
            [
                "trigger": ["url-filter": "^https?://([^/]+\\.)?\(NSRegularExpression.escapedPattern(for: domain))[:/]"],
                "action": ["type": "block"],
            ]
        }
        return String(decoding: try JSONEncoder().encode(rules), as: UTF8.self)
    }
}
