import Foundation
import MusicKit

/// Real songs, played through the phone owner's Apple Music subscription.
@MainActor
final class AppleMusic: MusicSource {
    static let genres = ["Pop", "Hip-Hop", "R&B", "Rock", "Country", "Dance", "Latin", "Alternative", "Metal", "Soul", "K-Pop", "Christmas", "Disney"]
    static let decades = ["60s", "70s", "80s", "90s", "2000s", "2010s", "2020s"]

    private let player = ApplicationMusicPlayer.shared
    private var catalog: [String: Song] = [:]
    private var ready: String?
    private var ending: Task<Void, Never>?

    // MARK: Finding songs

    func songs(for mix: SongMix) async throws -> [Tune] {
        guard await MusicAuthorization.request() == .authorized else {
            throw MusicError("Name That Tune needs access to Apple Music. Turn it on in Settings, under Apps, Name That Tune.")
        }
        do {
            guard try await MusicSubscription.current.canPlayCatalogContent else {
                throw MusicError("This phone needs an Apple Music subscription to play real songs. The built-in tunes work without one.")
            }
            let found = try await collect(mix)
            var seen = Set<String>()
            let tunes = found.shuffled().compactMap { song -> Tune? in
                guard song.playParameters != nil else { return nil }
                let t = remember(song)
                return seen.insert(Matching.key(t.title)).inserted ? t : nil
            }
            guard tunes.count >= 8 else { throw MusicError("Apple Music only found \(tunes.count) songs for that mix. Try something broader.") }
            return Array(tunes.prefix(150))
        } catch let e as MusicError { throw e } catch {
            throw MusicError("Apple Music didn't answer. Check the connection and try again. (\(error.localizedDescription))")
        }
    }

    private func collect(_ mix: SongMix) async throws -> [Song] {
        let theme = mix.theme.trimmingCharacters(in: .whitespacesAndNewlines)
        if !theme.isEmpty {
            var out: [Song] = []
            for name in await SongPicker.suggest(theme) { out += (try? await search(name, limit: 5)) ?? [] }
            if out.count < 25 { out += try await fromPlaylists(theme, playlists: 3) + search(theme, limit: 25) }
            return out
        }
        let decades = mix.decades.isEmpty ? [""] : Array(mix.decades), genres = mix.genres.isEmpty ? [""] : Array(mix.genres)
        let combos = decades.flatMap { d in genres.map { g in (d, g) } }.shuffled().prefix(8)
        var out: [Song] = []
        for (decade, genre) in combos {
            let term = decade.isEmpty && genre.isEmpty ? "Hits Essentials" : [decade, genre, genre.isEmpty ? "Hits Essentials" : "Essentials"].filter { !$0.isEmpty }.joined(separator: " ")
            out += try await fromPlaylists(term, playlists: combos.count == 1 ? 4 : 2)
        }
        guard !mix.decades.isEmpty else { return out }
        // Keep to the chosen decades when the dates allow. Remasters carry late dates, so never empty the set over it.
        let starts = mix.decades.compactMap { d in Int(d.dropLast()).map { $0 < 100 ? 1900 + $0 : $0 } }
        let dated = out.filter { s in year(s).map { y in starts.contains { ($0..<$0 + 10).contains(y) } } ?? true }
        return dated.count >= 20 ? dated : out
    }

    private func fromPlaylists(_ term: String, playlists count: Int) async throws -> [Song] {
        var request = MusicCatalogSearchRequest(term: term, types: [Playlist.self])
        request.limit = 15
        let all = Array(try await request.response().playlists)
        let editorial = all.filter { $0.curatorName?.contains("Apple Music") == true }
        var out: [Song] = []
        for p in (editorial + all.filter { x in !editorial.contains { $0.id == x.id } }).prefix(count) {
            guard let tracks = try? await p.with([.tracks]).tracks else { continue }
            out += tracks.compactMap { if case .song(let s) = $0 { s } else { nil } }
        }
        return out
    }

    private func search(_ term: String, limit: Int) async throws -> [Song] {
        var request = MusicCatalogSearchRequest(term: term, types: [Song.self])
        request.limit = limit
        return Array(try await request.response().songs)
    }

    private func year(_ s: Song) -> Int? { s.releaseDate.map { Calendar(identifier: .gregorian).component(.year, from: $0) } }

    private func remember(_ s: Song) -> Tune {
        catalog[s.id.rawValue] = s
        return Tune(id: s.id.rawValue, title: Tune.cleanTitle(s.title), artist: s.artistName, genre: s.genreNames.first { $0 != "Music" } ?? "",
                    year: year(s), artwork: s.artwork?.url(width: 600, height: 600), link: s.url)
    }

    /// Same artist, and songs whose titles share the most telling word.
    func lookalikes(for tune: Tune, in pool: [Tune]) async -> [Tune] {
        var extra = (try? await search(tune.artist, limit: 20)) ?? []
        if let word = Matching.words(tune.title).max(by: { $0.count < $1.count }) { extra += (try? await search(word, limit: 20)) ?? [] }
        return pool + extra.map(remember)
    }

    // MARK: Playing

    func prepare(_ tune: Tune) async throws {
        guard ready != tune.id, let song = catalog[tune.id] else { return }
        ready = nil
        player.queue = [song]
        try await player.prepareToPlay()
        ready = tune.id
    }

    func play(_ tune: Tune, clip: Double?, fromStart: Bool) async throws {
        ending?.cancel()
        ready = ready == tune.id ? ready : nil
        try await prepare(tune)
        let length = catalog[tune.id]?.duration ?? 60
        let from = fromStart ? 0 : Double.random(in: 0.1...0.7) * max(0, length - (clip ?? 0))
        // The position only sticks once the song is prepared.
        player.playbackTime = from
        try await player.play()
        // Wait for real sound, so the clip and the clock both start with it.
        let asked = Date()
        while player.state.playbackStatus != .playing || player.playbackTime <= from {
            if Date().timeIntervalSince(asked) > 5 { stop(); throw MusicError("Apple Music couldn't start that song.") }
            try await Task.sleep(for: .milliseconds(10))
        }
        guard let clip else { return }
        ending = Task { [weak self] in
            try? await Task.sleep(for: .seconds(clip), tolerance: .zero)
            if !Task.isCancelled { self?.player.pause() }
        }
    }

    func stop() {
        ending?.cancel()
        if player.state.playbackStatus == .playing { player.pause() }
    }
}
