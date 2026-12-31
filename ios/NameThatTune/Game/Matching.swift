import Foundation

/// Title comparison: how alike two songs are, and whether a typed guess is close enough.
enum Matching {
    private static let small: Set<String> = ["the", "a", "an", "of", "in", "to", "on", "is", "for"]

    static func words(_ text: String) -> [String] {
        let flat = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US")).lowercased()
            .replacingOccurrences(of: "&", with: "and")
        let kept = String(flat.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) || $0 == " " }.map(Character.init))
        let all = kept.split(separator: " ").map(String.init)
        let main = all.filter { !small.contains($0) }
        return main.isEmpty ? all : main
    }

    static func key(_ title: String) -> String { words(title).joined() }

    static func distance(_ a: String, _ b: String) -> Int {
        let a = Array(a), b = Array(b)
        if a.isEmpty || b.isEmpty { return max(a.count, b.count) }
        var row = Array(0...b.count)
        for i in 1...a.count {
            var diagonal = row[0]
            row[0] = i
            for j in 1...b.count {
                let above = row[j]
                row[j] = min(above + 1, row[j - 1] + 1, diagonal + (a[i - 1] == b[j - 1] ? 0 : 1))
                diagonal = above
            }
        }
        return row[b.count]
    }

    private static func near(_ a: String, _ b: String) -> Bool {
        if a == b { return true }
        let n = min(a.count, b.count)
        return distance(a, b) <= (n >= 7 ? 2 : n >= 4 ? 1 : 0)
    }

    private static func names(_ t: Tune) -> [String] {
        var out = [t.title] + t.aka
        out.append(t.title.replacingOccurrences(of: "\\(.*?\\)", with: "", options: .regularExpression))
        if let r = t.title.range(of: "\\(.*?\\)", options: .regularExpression) { out.append(String(t.title[r])) }
        return out
    }

    /// 0...1. `wholeOnly` ignores half-remembered titles.
    static func score(_ guess: String, _ tune: Tune, wholeOnly: Bool = false) -> Double {
        let g = words(guess), gs = g.joined()
        guard !gs.isEmpty else { return 0 }
        var best = 0.0
        for name in names(tune) {
            let w = words(name), ts = w.joined()
            guard !ts.isEmpty else { continue }
            best = max(best, 1 - Double(distance(gs, ts)) / Double(max(gs.count, ts.count)))
            let unique = Array(Set(w))
            let hit = unique.filter { x in g.contains { near(x, $0) } }
            if !wholeOnly, !hit.isEmpty, g.allSatisfy({ y in unique.contains { near($0, y) } }) {
                best = max(best, 0.5 + 0.5 * Double(hit.joined().count) / Double(unique.joined().count))
            }
        }
        return best
    }

    /// Right when the text is close to this song and no other song in play fits it as well.
    static func accepts(_ guess: String, for tune: Tune, among others: [Tune]) -> Bool {
        let g = words(guess)
        guard !g.isEmpty else { return false }
        let mine = key(tune.title)
        let rest = others.filter { $0.id != tune.id && key($0.title) != mine }
        // Words that also sit in another title ("christmas") are not enough on their own.
        let shared = rest.contains { o in names(o).contains { n in let w = words(n); return g.allSatisfy { y in w.contains { near($0, y) } } } }
        let s = score(guess, tune, wholeOnly: shared)
        return s >= 0.7 && !rest.contains { score(guess, $0, wholeOnly: true) >= s }
    }

    private static func pairs(_ t: String) -> Set<String> {
        let c = Array(words(t).joined(separator: " "))
        guard c.count > 1 else { return [] }
        return Set((0..<c.count - 1).map { String(c[$0...$0 + 1]) })
    }

    static func titleLikeness(_ a: String, _ b: String) -> Double {
        let A = pairs(a), B = pairs(b), wa = words(a)
        let shared = words(b).contains { $0.count > 3 && wa.contains($0) } ? 0.35 : 0
        return min(1, 2 * Double(A.intersection(B).count) / Double(max(1, A.count + B.count)) + shared)
    }

    private static func tuneLikeness(_ x: [[Double]], _ y: [[Double]]) -> Double {
        let n = min(x.count, y.count)
        guard n > 0 else { return 0 }
        var sum = 0.0
        for i in 0..<n {
            let pitch: Double = exp(-abs(x[i][0] - y[i][0]) / 3)
            let rhythm: Double = exp(-abs(x[i][1] - y[i][1]))
            sum += 0.7 * pitch + 0.3 * rhythm
        }
        return sum / Double(n)
    }

    /// How easily could you mistake b for a?
    static func likeness(_ a: Tune, _ b: Tune) -> Double {
        var s = 0.35 * titleLikeness(a.title, b.title) + 0.35 * tuneLikeness(a.contour, b.contour)
        if a.genre == b.genre { s += 0.12 }
        if !a.artist.isEmpty, a.artist == b.artist { s += 0.25 }
        if let x = a.year, let y = b.year {
            // Real songs sit decades apart at most. The old melodies span centuries.
            let old = a.artist.isEmpty, span: Double = old ? 100 : 15, weight: Double = old ? 0.08 : 0.2
            s += weight * max(0, 1 - Double(abs(x - y)) / span)
        }
        return s
    }

    /// The right answer plus the wrong ones most likely to be confused with it, shuffled.
    static func choices(for tune: Tune, from library: [Tune], count: Int) -> [Tune] {
        var seen: Set<String> = [key(tune.title)], sameArtist = 0, wrong: [Tune] = []
        let ranked = library.filter { $0.id != tune.id }.map { ($0, likeness(tune, $0) + Double.random(in: 0...0.06)) }.sorted { $0.1 > $1.1 }
        for (t, _) in ranked where wrong.count < count - 1 {
            if !t.artist.isEmpty, t.artist == tune.artist { if sameArtist >= 3 { continue }; sameArtist += 1 }
            if seen.insert(key(t.title)).inserted { wrong.append(t) }
        }
        return (wrong + [tune]).shuffled()
    }
}
