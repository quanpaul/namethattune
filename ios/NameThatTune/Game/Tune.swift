import Foundation

/// One song a player can be asked to name, wherever it comes from.
struct Tune: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    var artist = ""
    var genre = ""
    var year: Int?
    /// Other titles people may type for it.
    var aka: [String] = []
    /// Pitch step and length ratio between the opening notes, when known.
    var contour: [[Double]] = []
    /// Seconds in, when the chorus of this exact recording is known.
    var chorus: Double?
    var artwork: URL?
    var link: URL?

    var detail: String {
        [artist, artist.isEmpty ? genre : "", year.map(String.init) ?? ""].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    /// Drops "(feat. X)", "[Remastered 2011]", " - Live" and similar from a store title.
    static func cleanTitle(_ raw: String) -> String {
        let tags = "feat|with|remaster|version|mix|edit|live|mono|stereo|deluxe|bonus|from |soundtrack|explicit"
        var t = raw.replacingOccurrences(of: "\\s*[\\(\\[][^\\)\\]]*\\b(\(tags))[^\\)\\]]*[\\)\\]]", with: "", options: [.regularExpression, .caseInsensitive])
        t = t.replacingOccurrences(of: "\\s+-\\s+.*\\b(\(tags)).*$", with: "", options: [.regularExpression, .caseInsensitive])
        t = t.trimmingCharacters(in: .whitespaces)
        return t.isEmpty ? raw : t
    }
}
