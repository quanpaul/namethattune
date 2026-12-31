import Foundation
#if canImport(FoundationModels)
import FoundationModels

@available(iOS 26.0, *)
@Generable
private struct SongIdeas {
    @Guide(description: "Real, well-known songs, each written as song title then artist", .count(20))
    var songs: [String]
}
#endif

/// Turns a theme into songs to look up, using the AI model built into recent iPhones. Free, private, and no account.
enum SongPicker {
    static var isAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) { return SystemLanguageModel.default.isAvailable }
        #endif
        return false
    }

    /// Empty when the phone has no model or it declines. The caller then searches for the theme itself.
    static func suggest(_ theme: String) async -> [String] {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), isAvailable {
            let session = LanguageModelSession(instructions: "You choose songs for a name that tune party game. Pick famous songs most people would recognize.")
            return (try? await session.respond(to: "Choose songs that fit this theme: \(theme)", generating: SongIdeas.self).content.songs) ?? []
        }
        #endif
        return []
    }
}
