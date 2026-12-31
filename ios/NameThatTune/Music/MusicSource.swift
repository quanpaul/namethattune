import Foundation

struct SongMix: Equatable {
    var genres: Set<String> = []
    var eras: Set<String> = []
    /// Free text such as an artist, a mood or "songs a pirate would hum".
    var theme = ""
    /// Prefer songs whose chorus is known.
    var needsChorus = false
    /// With this many timed songs, a game on Easy leaves the others out.
    static let enough = 20
}

struct MusicError: LocalizedError {
    let errorDescription: String?
    var tooFew = false
    init(_ text: String, tooFew: Bool = false) { errorDescription = text; self.tooFew = tooFew }
}

/// Where songs come from. Apple Music and the built-in tunes both fit behind this.
@MainActor
protocol MusicSource: AnyObject {
    /// Songs that fit the mix. Throws a message fit to show the players.
    func songs(for mix: SongMix) async throws -> [Tune]
    /// Extra songs that could be mistaken for this one.
    func lookalikes(for tune: Tune, in pool: [Tune]) async -> [Tune]
    /// Gets a song ready so it can start at once.
    func prepare(_ tune: Tune) async throws
    /// Returns once sound is actually coming out, with the part that played. A nil clip keeps playing until stop().
    @discardableResult
    func play(_ tune: Tune, clip: Double?, part: SongPart) async throws -> SongPart
    func stop()
}
