import Foundation

/// Which part of the song players hear.
enum Difficulty: String, Codable, CaseIterable, Identifiable, Sendable {
    var id: Self { self }
    case easy = "Easy", medium = "Medium", hard = "Hard", expert = "Expert"

    var part: SongPart { switch self { case .easy: .chorus; case .medium: .start; case .hard: .random; case .expert: .ending } }
    var headline: String {
        switch self { case .easy: "The chorus"; case .medium: "The very start"; case .hard: "A random spot"; case .expert: "The ending" }
    }
    /// Shown when someone presses and holds the level.
    var explanation: String {
        switch self {
        case .easy: "You hear the part everyone sings, usually with the title in it. If a song's chorus isn't known yet, it plays from the start."
        case .medium: "You hear the first seconds. Famous intros give it away, but plenty of songs open with just drums or a quiet build."
        case .hard: "You could land anywhere, from a hook to the middle of a verse."
        case .expert: "You hear the last stretch or the fade-out, which people rarely remember."
        }
    }
    /// How the ready screens describe the clip.
    var clipNote: String {
        switch self {
        case .easy: "The clip comes from the chorus."
        case .medium: "The clip is the very start of the song."
        case .hard: "The clip can start anywhere in the song."
        case .expert: "The clip comes from the end of the song."
        }
    }
}

enum SongPart: Sendable {
    case chorus, start, random, ending

    /// Seconds into a recording to start from, and the part that really is. A chorus nobody has timed falls back to the start.
    func place(length: Double, clip: Double?, chorus: Double?) -> (seconds: Double, part: SongPart) {
        let room = max(0, length - (clip ?? 0))
        switch self {
        case .chorus:
            guard let chorus, chorus < room else { return (0, .start) }
            return (chorus, .chorus)
        case .start: return (0, .start)
        case .random: return (Double.random(in: 0.1...0.7) * room, .random)
        // Clear of the last few seconds, which are often silent.
        case .ending: return (max(0, min(Double.random(in: 0.86...0.94) * length, room - 6)), .ending)
        }
    }
}

/// Where choruses start, worked out ahead of time by the chorus finder. See `chorus-finder/README.md`.
struct ChorusTimes: Sendable {
    struct Entry: Sendable { let length: Double, start: Double, sure: Bool }
    static let shared = ChorusTimes()
    let songs: [String: Entry]

    init(bundle: Bundle = Bundle(for: GameModel.self)) {
        var songs: [String: Entry] = [:]
        if let url = bundle.url(forResource: "choruses", withExtension: "json"), let data = try? Data(contentsOf: url),
           let rows = try? JSONSerialization.jsonObject(with: data) as? [[Any]] {
            for row in rows where row.count == 5 {
                guard let title = row[0] as? String, let artist = row[1] as? String, let length = row[2] as? Double, let start = row[3] as? Double, let sure = row[4] as? Int else { continue }
                songs[HitList.key(title, artist)] = Entry(length: length, start: start, sure: sure == 1)
            }
        }
        self.songs = songs
    }

    func entry(_ title: String, _ artist: String) -> Entry? { songs[HitList.key(title, artist)] }
    /// Only for a recording as long as the one that was timed. Another cut has its chorus somewhere else.
    func start(title: String, artist: String, length: Double?) -> Double? {
        guard let length, let e = entry(title, artist), abs(e.length - length) <= 3 else { return nil }
        return e.start
    }
}
