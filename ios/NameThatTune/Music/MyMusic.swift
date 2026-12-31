import Foundation
import MediaPlayer

/// Songs already saved in the phone owner's own library: bought, synced from a computer, or added from Apple Music.
@MainActor
final class MyMusic: MusicSource {
    static let prefix = "mine-"
    private let player = MPMusicPlayerController.applicationMusicPlayer
    private var items: [String: MPMediaItem] = [:]
    private var ready: String?
    private var ending: Task<Void, Never>?

    func songs(for mix: SongMix) async throws -> [Tune] {
        let status = await withCheckedContinuation { c in MPMediaLibrary.requestAuthorization { c.resume(returning: $0) } }
        guard status == .authorized else {
            throw MusicError("Name That Tune needs access to your music library. Turn it on in Settings, under Apps, Name That Tune.")
        }
        var seen = Set<String>()
        items = [:]
        var tunes: [Tune] = [], timed: [Tune] = []
        for item in (MPMediaQuery.songs().items ?? []).shuffled() {
            guard let title = item.title, !title.isEmpty, item.mediaType.contains(.music), item.playbackDuration > 45 else { continue }
            let t = Tune(id: Self.prefix + String(item.persistentID), title: Tune.cleanTitle(title), artist: item.artist ?? item.albumArtist ?? "", genre: item.genre ?? "", year: Self.year(item),
                         chorus: ChorusTimes.shared.start(title: title, artist: item.artist ?? item.albumArtist ?? "", length: item.playbackDuration))
            guard Self.fits(t, mix), seen.insert(Matching.key(t.title)).inserted else { continue }
            items[t.id] = item
            tunes.append(t)
            if t.chorus != nil { timed.append(t) }
            // Easy looks through the whole library for songs with a known chorus.
            if mix.needsChorus ? timed.count == 150 : tunes.count == 300 { break }
        }
        if mix.needsChorus { tunes = timed.count >= SongMix.enough ? timed : Array((timed + tunes.filter { $0.chorus == nil }).prefix(300)) }
        guard tunes.count >= 8 else {
            let what = mix.genres.isEmpty && mix.eras.isEmpty ? "Your library has" : "Your library has only"
            throw MusicError("\(what) \(tunes.count) songs that fit. The game needs 8. Try more genres and eras, or add Apple Music hits.", tooFew: true)
        }
        return tunes
    }

    private static func year(_ item: MPMediaItem) -> Int? {
        if let y = item.value(forProperty: "year") as? Int, y > 1900 { return y }
        return item.releaseDate.map { Calendar(identifier: .gregorian).component(.year, from: $0) }
    }

    /// Uses the hit list when it knows the song, and the song's own labels when it doesn't.
    nonisolated static func fits(_ t: Tune, _ mix: SongMix, hits: HitList = .shared, now: Date = Date()) -> Bool {
        let known = hits.tags(title: t.title, artist: t.artist)
        if !mix.eras.isEmpty {
            var eras = known?.eras ?? []
            if eras.isEmpty, let y = t.year {
                if (1970..<2030).contains(y) { eras.insert(["70s", "80s", "90s", "00s", "10s", "20s"][(y - 1970) / 10]) }
                if y >= Calendar(identifier: .gregorian).component(.year, from: now) - 1 { eras.insert("Current") }
            }
            if eras.isDisjoint(with: mix.eras) { return false }
        }
        if mix.genres.isEmpty { return true }
        if let known, !known.genres.isDisjoint(with: mix.genres) { return true }
        return mix.genres.contains { name in
            guard let choice = GenreChoice.named(name) else { return false }
            if let singers = choice.singers {
                let artist = Matching.key(t.artist)
                return Singer.list(singers).contains { artist.hasPrefix(Matching.key($0.name)) }
            }
            return choice.chart.contains { t.genre.localizedCaseInsensitiveContains($0) }
        }
    }

    func lookalikes(for tune: Tune, in pool: [Tune]) async -> [Tune] { pool }

    func prepare(_ tune: Tune) async throws {
        guard ready != tune.id, let item = items[tune.id] else { return }
        ready = nil
        player.setQueue(with: MPMediaItemCollection(items: [item]))
        try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
            player.prepareToPlay(completionHandler: { error in
                if let error { c.resume(throwing: error) } else { c.resume() }
            })
        }
        ready = tune.id
    }

    func play(_ tune: Tune, clip: Double?, part: SongPart) async throws -> SongPart {
        ending?.cancel()
        try await prepare(tune)
        guard let item = items[tune.id] else { throw MusicError("That song is no longer in the library.") }
        let (from, played) = part.place(length: item.playbackDuration, clip: clip, chorus: tune.chorus)
        player.currentPlaybackTime = from
        player.play()
        let asked = Date()
        while player.playbackState != .playing || player.currentPlaybackTime <= from {
            if Date().timeIntervalSince(asked) > 5 { stop(); ready = nil; throw MusicError("“\(tune.title)” wouldn't play.") }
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
        if player.playbackState == .playing { player.pause() }
    }
}

/// Apple Music hits and the owner's library in one game, about half and half.
@MainActor
final class MixedMusic: MusicSource {
    private let hits: AppleMusic, mine: MyMusic
    init(hits: AppleMusic, mine: MyMusic) { self.hits = hits; self.mine = mine }

    func songs(for mix: SongMix) async throws -> [Tune] {
        let big = try await hits.songs(for: mix)
        // A library with little to add shouldn't stop the game.
        let own: [Tune]
        do { own = try await mine.songs(for: mix) } catch let e as MusicError where e.tooFew { own = [] }
        let titles = Set(own.prefix(big.count).map { Matching.key($0.title) })
        return Array(own.prefix(big.count)) + big.filter { !titles.contains(Matching.key($0.title)) }
    }
    private func home(of t: Tune) -> MusicSource { t.id.hasPrefix(MyMusic.prefix) ? mine : hits }
    func lookalikes(for tune: Tune, in pool: [Tune]) async -> [Tune] { await home(of: tune).lookalikes(for: tune, in: pool) }
    func prepare(_ tune: Tune) async throws { try await home(of: tune).prepare(tune) }
    func play(_ tune: Tune, clip: Double?, part: SongPart) async throws -> SongPart { try await home(of: tune).play(tune, clip: clip, part: part) }
    func stop() { hits.stop(); mine.stop() }
}
