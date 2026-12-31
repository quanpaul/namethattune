import Foundation

/// The bundled list of songs people know, by genre and era. Built from the Billboard Hot 100, with hand picks where that chart is thin.
struct HitList {
    struct Hit: Equatable, Sendable { let title: String, artist: String, year: Int? }

    static let shared = HitList()
    /// Genre, then era, then the songs with the biggest first.
    let songs: [String: [String: [Hit]]]
    /// The genres and eras a song sits in, for finding songs in someone's own library.
    private let tags: [String: (genres: Set<String>, eras: Set<String>)]

    init(bundle: Bundle = Bundle(for: GameModel.self)) {
        var songs: [String: [String: [Hit]]] = [:], tags: [String: (genres: Set<String>, eras: Set<String>)] = [:]
        if let url = bundle.url(forResource: "hits", withExtension: "json"), let data = try? Data(contentsOf: url),
           let raw = try? JSONSerialization.jsonObject(with: data) as? [String: [String: [[Any]]]] {
            for (genre, eras) in raw {
                for (era, rows) in eras {
                    var hits: [Hit] = []
                    for row in rows where row.count == 3 {
                        guard let title = row[0] as? String, let artist = row[1] as? String else { continue }
                        let year = row[2] as? Int ?? 0
                        hits.append(Hit(title: title, artist: artist, year: year > 0 ? year : nil))
                        let k = Self.key(title, artist)
                        tags[k, default: ([], [])].genres.insert(genre)
                        tags[k, default: ([], [])].eras.insert(era)
                    }
                    songs[genre, default: [:]][era] = hits
                }
            }
        }
        self.songs = songs; self.tags = tags
    }

    static func key(_ title: String, _ artist: String) -> String { Matching.key(Tune.cleanTitle(title)) + "|" + (Matching.words(artist).first ?? "") }
    func tags(title: String, artist: String) -> (genres: Set<String>, eras: Set<String>)? { tags[Self.key(title, artist)] }

    /// A shuffled hand of songs for the mix, dealt evenly across the chosen genres and eras. Nothing chosen means everything.
    func deal(_ mix: SongMix, count: Int) -> [Hit] {
        guard mix.needsChorus else { return deal(mix, count: count) { _ in true } }
        // The surest chorus times first, then the likely ones. Other songs only fill in when those are too few to play with.
        let times = ChorusTimes.shared
        var out = deal(mix, count: count) { times.entry($0.title, $0.artist)?.sure == true }
        if out.count < count { out += deal(mix, count: count - out.count) { times.entry($0.title, $0.artist)?.sure == false } }
        if out.count < SongMix.enough { out += deal(mix, count: count - out.count) { times.entry($0.title, $0.artist) == nil } }
        return out
    }
    private func deal(_ mix: SongMix, count: Int, where fits: (Hit) -> Bool) -> [Hit] {
        let genres = mix.genres.isEmpty ? Set(songs.keys) : mix.genres
        let piles = genres.flatMap { g in (songs[g] ?? [:]).filter { mix.eras.isEmpty || mix.eras.contains($0.key) }.map { $0.value.filter(fits).shuffled() } }.shuffled()
        var out: [Hit] = [], seen = Set<String>()
        for i in 0..<(piles.map(\.count).max() ?? 0) {
            for pile in piles where i < pile.count {
                if seen.insert(Self.key(pile[i].title, pile[i].artist)).inserted { out.append(pile[i]) }
                if out.count == count { return out }
            }
        }
        return out
    }
}
