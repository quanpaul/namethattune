import Foundation
import MusicKit

/// Real songs, played through the phone owner's Apple Music subscription.
@MainActor
final class AppleMusic: MusicSource {
    /// What players see, what to search for, and the first year it covers. "Current" is the charts right now.
    static let eras: [(name: String, search: String, from: Int)] = [("70s", "70s", 1970), ("80s", "80s", 1980), ("90s", "90s", 1990), ("00s", "2000s", 2000), ("10s", "2010s", 2010), ("20s", "2020s", 2020), ("Current", "", 0)]

    private let player = ApplicationMusicPlayer.shared
    private var catalog: [String: Song] = [:]
    /// First chart years from the hit list. Store dates are often a remaster's.
    private var years: [String: Int] = [:]
    private var ready: String?
    /// On when only girl or boy singers were asked for, so wrong answers keep to that too.
    private var singersOnly = false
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
            guard tunes.count >= 8 else { throw MusicError("Apple Music only found \(tunes.count) songs for that mix. Try something broader.", tooFew: true) }
            let timed = tunes.filter { $0.chorus != nil }
            return Array((mix.needsChorus && timed.count >= SongMix.enough ? timed : tunes).prefix(150))
        } catch let e as MusicError { throw e } catch {
            throw MusicError("Apple Music didn't answer. Check the connection and try again. (\(error.localizedDescription))")
        }
    }

    private func collect(_ mix: SongMix) async throws -> [Song] {
        singersOnly = false
        let theme = mix.theme.trimmingCharacters(in: .whitespacesAndNewlines)
        if !theme.isEmpty {
            var out: [Song] = []
            for name in await SongPicker.suggest(theme) { out += (try? await search(name, limit: 5)) ?? [] }
            if out.count < 25 { out += try await fromPlaylists(theme, playlists: 3) + search(theme, limit: 25) }
            return out
        }
        let eras = Self.eras.filter { mix.eras.contains($0.name) }
        let chosen = GenreChoice.all.filter { mix.genres.contains($0.name) }
        singersOnly = chosen.contains { $0.singers != nil }
        // Songs people know come first. Playlists only fill in when too few of them turn up.
        let known = await lookUp(HitList.shared.deal(mix, count: 48))
        if known.count >= 20 { return known }
        return known + (try await browse(eras: eras, chosen: chosen))
    }

    /// Finds listed hits in the store, a few at a time.
    private func lookUp(_ hits: [HitList.Hit]) async -> [Song] {
        var out: [Song] = []
        for start in stride(from: 0, to: hits.count, by: 8) {
            if Task.isCancelled { break }
            await withTaskGroup(of: Song?.self) { group in
                for hit in hits[start..<min(start + 8, hits.count)] { group.addTask { await self.find(hit) } }
                for await song in group { if let song { out.append(song) } }
            }
        }
        return out
    }
    private func find(_ hit: HitList.Hit) async -> Song? {
        let title = Tune.cleanTitle(hit.title)
        guard let lead = Matching.words(hit.artist).first, let songs = try? await search("\(title) \(hit.artist)", limit: 6) else { return nil }
        let right = songs.filter { s in
            Matching.words(s.artistName).contains(lead) && Matching.score(title, Tune(id: "", title: Tune.cleanTitle(s.title)), wholeOnly: true) > 0.8
        }
        let plain = right.first { !$0.title.localizedCaseInsensitiveContains("live") && !$0.title.localizedCaseInsensitiveContains("remix") }
        // The cut whose chorus was timed, when the store has it.
        let timed = right.first { ChorusTimes.shared.start(title: hit.title, artist: hit.artist, length: $0.duration) != nil }
        guard let song = timed ?? plain ?? right.first else { return nil }
        if let y = hit.year { years[song.id.rawValue] = y }
        return song
    }

    private func browse(eras: [(name: String, search: String, from: Int)], chosen: [GenreChoice]) async throws -> [Song] {
        if let singers = chosen.compactMap(\.singers).first { return try await sung(by: singers, eras: eras.map(\.from)) }
        let decades = eras.isEmpty ? [""] : eras.map(\.search)
        let genres = chosen.isEmpty ? [GenreChoice(name: "")] : chosen
        let combos = decades.flatMap { d in genres.map { g in (d, g) } }.shuffled().prefix(8)
        var out: [Song] = []
        for (decade, genre) in combos {
            if decade.isEmpty, !eras.isEmpty { out += try await current(genre); continue }
            let term = [decade, genre.search, genre.search.isEmpty ? "Hits Essentials" : "Essentials"].filter { !$0.isEmpty }.joined(separator: " ")
            out += try await fromPlaylists(term, playlists: combos.count == 1 ? 4 : 2)
        }
        guard !eras.isEmpty else { return out }
        // Keep to the chosen decades when the dates allow. Remasters carry late dates, so never empty the set over it.
        let dated = out.filter { inEras($0, eras.map(\.from)) }
        return dated.count >= 20 ? dated : out
    }

    /// `from` is the first year of a decade, or 0 for right now.
    private func inEras(_ s: Song, _ from: [Int]) -> Bool {
        guard !from.isEmpty, let y = year(s) else { return true }
        let thisYear = Calendar(identifier: .gregorian).component(.year, from: Date())
        return from.contains { $0 == 0 ? y >= thisYear - 1 : ($0..<$0 + 10).contains(y) }
    }

    /// Songs by singers from the list who were big in the chosen eras.
    private func sung(by singers: GenreChoice.Singers, eras: [Int]) async throws -> [Song] {
        let fitting = Singer.list(singers).filter { s in eras.isEmpty || eras.contains { $0 == 0 ? s.to >= 2020 : s.from <= $0 && $0 <= s.to } }
        var out: [Song] = []
        for s in fitting.shuffled().prefix(18) {
            let songs = try await search(s.name, limit: 25)
            // Leads only: a guest verse shouldn't count.
            out += songs.filter { $0.artistName.lowercased().hasPrefix(s.name.lowercased()) && inEras($0, eras) }.shuffled().prefix(9)
        }
        return out
    }

    /// The most played songs right now, topped up from "today's hits" playlists when a genre is chosen.
    private func current(_ genre: GenreChoice) async throws -> [Song] {
        var request = MusicCatalogChartsRequest(kinds: [.mostPlayed], types: [Song.self])
        request.limit = 50
        let charts = try await request.response().songCharts.flatMap { Array($0.items) }
        if genre.name.isEmpty { return charts }
        return charts.filter { s in genre.chart.contains { g in s.genreNames.contains { $0.localizedCaseInsensitiveContains(g) } } } + (try await fromPlaylists("Today's \(genre.search) hits", playlists: 2))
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

    private func year(_ s: Song) -> Int? { years[s.id.rawValue] ?? s.releaseDate.map { Calendar(identifier: .gregorian).component(.year, from: $0) } }

    private func remember(_ s: Song) -> Tune {
        catalog[s.id.rawValue] = s
        return Tune(id: s.id.rawValue, title: Tune.cleanTitle(s.title), artist: s.artistName, genre: s.genreNames.first { $0 != "Music" } ?? "",
                    year: year(s),
                    chorus: ChorusTimes.shared.start(title: s.title, artist: s.artistName, length: s.duration), artwork: s.artwork?.url(width: 600, height: 600), link: s.url)
    }

    /// Same artist, and songs whose titles share the most telling word.
    func lookalikes(for tune: Tune, in pool: [Tune]) async -> [Tune] {
        var extra = (try? await search(tune.artist, limit: 20)) ?? []
        if !singersOnly, let word = Matching.words(tune.title).max(by: { $0.count < $1.count }) { extra += (try? await search(word, limit: 20)) ?? [] }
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

    func play(_ tune: Tune, clip: Double?, part: SongPart) async throws -> SongPart {
        ending?.cancel()
        ready = ready == tune.id ? ready : nil
        try await prepare(tune)
        let length = catalog[tune.id]?.duration ?? 60
        let (from, played) = part.place(length: length, clip: clip, chorus: tune.chorus)
        // The position only sticks once the song is prepared.
        player.playbackTime = from
        try await player.play()
        // Wait for real sound, so the clip and the clock both start with it.
        let asked = Date()
        while player.state.playbackStatus != .playing || player.playbackTime <= from {
            if Date().timeIntervalSince(asked) > 5 { stop(); throw MusicError("Apple Music couldn't start that song.") }
            try await Task.sleep(for: .milliseconds(10))
        }
        guard let clip else { return played }
        ending = Task { [weak self] in
            try? await Task.sleep(for: .seconds(clip), tolerance: .zero)
            if !Task.isCancelled { self?.player.pause() }
        }
        return played
    }

    func stop() {
        ending?.cancel()
        if player.state.playbackStatus == .playing { player.pause() }
    }
}
