//
//  Municipality.swift
//  FiscalCode
//

import Foundation

/// An Italian municipality with its cadastral (Belfiore) code.
/// Municipalities come from https://github.com/Samurai016/Comuni-ITA (active and suppressed), countries from ISTAT.
struct Municipality: Identifiable, Hashable {
    let name: String
    let province: String
    let cadastralCode: String

    var id: String { name + cadastralCode }
    var displayName: String { province.isEmpty ? name : "\(name) (\(province))" }

    /// Municipalities plus the countries in the user's language, loaded once.
    static let all: [Municipality] = load("comuni") + countries(language: Bundle.main.preferredLocalizations.first ?? "en")

    /// Countries (and former states) with their `Z` codes, named in Italian or English.
    static func countries(language: String) -> [Municipality] {
        load(language == "it" ? "countries_it" : "countries_en")
    }

    /// Reads a bundled CSV with `name;province;code` or `name;code` per line.
    private static func load(_ resource: String) -> [Municipality] {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "csv"),
              let content = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return content.split(separator: "\n").compactMap { line in
            let parts = line.split(separator: ";", omittingEmptySubsequences: false).map(String.init)
            guard parts.count >= 2, let code = parts.last else { return nil }
            return Municipality(name: parts[0], province: parts.count == 3 ? parts[1] : "", cadastralCode: code)
        }
    }

    /// Case- and accent-insensitive search, names starting with the query first.
    static func search(_ query: String, limit: Int = 50) -> [Municipality] {
        let q = query.trimmingCharacters(in: .whitespaces)
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
        guard !q.isEmpty else { return [] }
        var prefix: [Municipality] = []
        var other: [Municipality] = []
        for m in all {
            let n = m.name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            if n.hasPrefix(q) { prefix.append(m) } else if n.contains(q) { other.append(m) }
            if prefix.count >= limit { break }
        }
        return Array((prefix + other).prefix(limit))
    }
}
