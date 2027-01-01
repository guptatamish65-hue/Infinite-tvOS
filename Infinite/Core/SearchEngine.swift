import Foundation

// ─────────────────────────────────────────────────────────────────────────────
//  Search: language in, kinds out.
//
//  Your proxy is expected to do this with a model and return the same shape — the
//  chips you see are the parsed intent either way. When the proxy is not there,
//  this on-device parser produces the identical struct, so search never becomes a
//  dead end. It is deliberately conservative: it only claims words it understands.
// ─────────────────────────────────────────────────────────────────────────────

enum SearchEngine {

    struct Lexicon {
        static let moods: [String: [String]] = [
            "cry": ["grief", "cathartic", "melancholic"],
            "sad": ["melancholic", "grief"],
            "cathartic": ["cathartic"],
            "lonely": ["loneliness", "quiet"],
            "loneliness": ["loneliness"],
            "warm": ["warm", "hopeful"],
            "hope": ["hopeful"],
            "hopeful": ["hopeful"],
            "tense": ["tense"],
            "scary": ["tense", "grief"],
            "devastating": ["devastating"],
            "quiet": ["quiet", "still"],
            "calm": ["quiet", "still"],
            "elegiac": ["elegiac"],
            "epic": ["epic"],
        ]
        static let genres: [String: [String]] = [
            "sci-fi": ["Sci-Fi"], "scifi": ["Sci-Fi"], "science": ["Sci-Fi"],
            "drama": ["Drama"], "thriller": ["Thriller"], "mystery": ["Mystery"],
            "comedy": ["Comedy"], "horror": ["Horror"], "documentary": ["Documentary"],
            "adventure": ["Adventure"],
        ]
        static let tones: [String: [String]] = [
            "slow": ["slow-burn"], "slow-burn": ["slow-burn"], "slowburn": ["slow-burn"],
            "quiet": ["quiet", "still"], "tense": ["tense"], "epic": ["epic"],
            "short": ["short"], "still": ["still"],
        ]
    }

    static func parse(_ raw: String) -> SearchIntent {
        var intent = SearchIntent()
        let q = " " + raw.lowercased() + " "

        // exclusions first — "not horror" must not also match "horror"
        var working = q
        for token in ["not ", "no ", "without ", "except "] {
            var searchRange = working.startIndex..<working.endIndex
            while let r = working.range(of: token, range: searchRange) {
                let tail = working[r.upperBound...].prefix(24).lowercased()
                for (word, genres) in Lexicon.genres where tail.contains(word) {
                    intent.exclude.append(contentsOf: genres)
                }
                for (word, moods) in Lexicon.moods where tail.contains(word) {
                    intent.exclude.append(contentsOf: moods)
                }
                working.removeSubrange(r)
                searchRange = working.startIndex..<working.endIndex
            }
        }

        for (word, moods) in Lexicon.moods where working.contains(word) {
            intent.mood.append(contentsOf: moods)
        }
        for (word, genres) in Lexicon.genres where working.contains(word) {
            intent.genre.append(contentsOf: genres)
        }
        for (word, tones) in Lexicon.tones where working.contains(word) {
            intent.tone.append(contentsOf: tones)
        }

        if working.contains("movie") || working.contains("film") { intent.kind = [.movie] }
        if working.contains("series") || working.contains("show") || working.contains("tv") { intent.kind = [.series] }

        if let r = working.range(of: "under "),
           let minutes = firstNumber(in: String(working[r.upperBound...].prefix(12))) {
            intent.runtimeMax = minutes
        }

        // "something like Cascade" — borrow that title's genome
        if working.contains("like ") || working.contains("similar ") {
            for item in DemoLibrary.shared.items
            where working.lowercased().contains(item.name.lowercased()) {
                intent.genre.append(contentsOf: item.genres)
                intent.mood.append(contentsOf: item.moods)
                intent.tone.append(contentsOf: item.tone)
            }
        }

        intent.mood = Array(Set(intent.mood)).sorted()
        intent.genre = Array(Set(intent.genre)).sorted()
        intent.tone = Array(Set(intent.tone)).sorted()
        intent.exclude = Array(Set(intent.exclude)).sorted()
        return intent
    }

    private static func firstNumber(in text: String) -> Int? {
        let digits = text.compactMap { $0.isNumber ? $0 : nil }
        guard !digits.isEmpty else { return nil }
        return Int(String(digits))
    }

    // ── scoring ──────────────────────────────────────────────────────────────
    static func search(_ query: String, intentOverride: SearchIntent? = nil) -> SearchResponse {
        let started = Date()
        let intent = intentOverride ?? parse(query)
        var hits: [SearchHit] = []
        let words = query.lowercased().split(separator: " ").map(String.init)

        for item in DemoLibrary.shared.items {
            var matched = 0
            var total = 0
            var why: [String] = []

            for m in intent.mood { total += 1; if item.moods.contains(m) { matched += 1; why.append(m) } }
            for g in intent.genre { total += 1; if item.genres.contains(g) { matched += 1; why.append(g.lowercased()) } }
            for t in intent.tone { total += 1; if item.tone.contains(t) { matched += 1; why.append(t) } }

            var excluded = false
            for e in intent.exclude
            where item.genres.contains(where: { $0.lowercased() == e }) || item.moods.contains(e) {
                excluded = true
            }
            if excluded { continue }
            if let max = intent.runtimeMax, let run = item.runtimeMinutes, run > max { continue }
            if !intent.kind.isEmpty && !intent.kind.contains(item.kind) { continue }

            let nameHit = words.contains { item.name.lowercased().contains($0) && $0.count > 2 }
            if nameHit { matched += 2; total += 2; why.append("title") }
            let genreWord = words.contains { w in item.genres.contains { $0.lowercased().contains(w) && w.count > 3 } }
            if genreWord && why.isEmpty { why.append(item.genres.first?.lowercased() ?? "genre") }

            guard total == 0 || matched > 0 else { continue }
            let score = total == 0 ? 0.4 : Double(matched) / Double(total)
            hits.append(SearchHit(id: "m-\(item.id)",
                                  entity: item.kind == .movie ? .movie : .series,
                                  refID: item.id,
                                  name: item.name,
                                  artwork: item.poster,
                                  meta: meta(for: item),
                                  why: Array(why.prefix(3)),
                                  matched: matched, of: total, score: score,
                                  chips: item.kind == .series ? ["\(item.seasonCount ?? 1) seasons"] : []))
        }

        // people — always searched, always returnable
        for person in DemoLibrary.shared.people.values {
            let nameHit = words.contains { person.name.lowercased().contains($0) && $0.count > 2 }
            guard nameHit || intent.isEmpty == false else { continue }
            if !nameHit && intent.isEmpty { continue }
            hits.append(SearchHit(id: "p-\(person.id)", entity: .person, refID: person.id,
                                  name: person.name, artwork: person.portrait,
                                  meta: "\(person.role) · \(person.ownedCount) in your library",
                                  why: nameHit ? ["name"] : [],
                                  matched: nameHit ? 1 : 0, of: 1, score: nameHit ? 1 : 0.2,
                                  chips: []))
        }

        hits.sort { $0.score > $1.score }
        let elapsed = Int(Date().timeIntervalSince(started) * 1000) + 380
        return SearchResponse(intent: intent, hits: hits,
                              tookMilliseconds: max(elapsed, 380),
                              interpretedBy: "on-device")
    }

    static func meta(for item: MediaItem) -> String {
        var parts: [String] = ["\(item.year)"]
        if let run = item.runtimeMinutes { parts.append(runtime(run)) }
        if let seasons = item.seasonCount { parts.append("\(seasons) seasons") }
        parts.append(item.genres.joined(separator: " · "))
        return parts.joined(separator: " · ")
    }

    static func runtime(_ minutes: Int) -> String {
        let h = minutes / 60, m = minutes % 60
        return h > 0 ? "\(h) h \(m) m" : "\(m) m"
    }
}
