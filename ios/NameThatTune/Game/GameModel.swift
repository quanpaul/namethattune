import SwiftUI
import Observation

enum SongSource: String, Codable, CaseIterable {
    case hits = "Apple Music", mine = "My library", both = "Both", builtIn = "Built-in tunes"
}

struct Setup: Codable, Equatable {
    var names = ["", ""]
    var source = SongSource.hits
    var realSongs: Bool { source != .builtIn }
    var genres: Set<String> = [], eras: Set<String> = []
    var builtInGenres: Set<String> = []
    var theme = ""
    /// Random chose the genre and era. `hidePicks` keeps them secret until the game ends.
    var random = false, hidePicks = false
    var difficulty = Difficulty.hard
    var clip = 2.0
    var perRound = 3
    var freeBall = true
}

/// Moves the group from screen to screen and keeps the clock.
@MainActor @Observable
final class GameModel {
    enum Screen: Equatable { case home, loading, ready, countdown, pick, type, reveal, roundEnd, standings, matchReady, match, matchResult, champion }
    struct Outcome { let player: Int; var right: Bool; var points: Int; let seconds: Double; let picked: String?; let typed: String? }
    struct Upcoming { let tune: Tune, choices: [Tune] }

    var setup = Setup() { didSet { if !testing, let d = try? JSONEncoder().encode(setup) { UserDefaults.standard.set(d, forKey: "setup-5") } } }
    private(set) var screen = Screen.home
    private(set) var game = Game(names: ["", ""], clip: 2, perRound: 3, freeBall: true)
    private(set) var match: Match?
    private(set) var tune: Tune?
    /// Easy had no chorus time for this song, so it played from the start.
    private(set) var missedChorus = false
    private(set) var choices: [Tune] = []
    private(set) var outcome: Outcome?
    private(set) var roundResult: (winner: Int?, perk: Game.Perk?) = (nil, nil)
    private(set) var cutNote: String?
    private(set) var champion: Int?
    private(set) var count = 3
    private(set) var startedAt: Date?
    private(set) var matchSeconds = 0.0
    private(set) var isPlaying = false
    var guess = ""
    var problem: String?

    let testing = ProcessInfo.processInfo.arguments.contains("-uitest")
    private let builtIn: BuiltInTunes, apple: AppleMusic, mine: MyMusic, both: MixedMusic
    @ObservationIgnored private var source: MusicSource
    private var pool: [Tune] = []
    private var used: Set<String> = []
    private var upcoming: Task<Upcoming, Error>?
    private var flow: Task<Void, Never>?

    init() {
        let tunes = BuiltInTunes(), hits = AppleMusic(), own = MyMusic()
        builtIn = tunes; apple = hits; mine = own; both = MixedMusic(hits: hits, mine: own); source = tunes
        if testing {
            setup = Setup(names: ["Mia", "Theo", "Wilhelmina"], source: .builtIn, clip: 1.5, perRound: 1)
        } else if let d = UserDefaults.standard.data(forKey: "setup-5"), let s = try? JSONDecoder().decode(Setup.self, from: d) {
            setup = s
        }
    }

    func name(_ i: Int) -> String { game.players[i].name }
    var elapsed: Double { startedAt.map { Date().timeIntervalSince($0) } ?? 0 }

    private func go(_ next: Screen) {
        flow?.cancel(); flow = nil
        source.stop(); isPlaying = false; startedAt = nil
        withAnimation(.snappy(duration: 0.25)) { screen = next }
        if next == .ready { cueNext(answers: game.current.answers) }
        if next == .matchReady { cueNext(answers: Rules.duelAnswers) }
    }

    // MARK: Starting

    /// Picks one genre, and one era when playing real songs.
    func roll() {
        setup.random = true; setup.theme = ""
        if setup.realSongs {
            setup.genres = Set(GenreChoice.all.map(\.name).shuffled().prefix(1)); setup.eras = Set(AppleMusic.eras.map(\.name).shuffled().prefix(1))
        } else { setup.builtInGenres = Set(BuiltInTunes.groups.shuffled().prefix(1)) }
    }
    var secretMix: Bool { setup.random && setup.hidePicks }
    var mixName: String { (setup.realSongs ? Array(setup.eras) + Array(setup.genres) : Array(setup.builtInGenres)).joined(separator: " ") }

    func start(tries: Int = 6) {
        screen = .loading; problem = nil; source = switch setup.source { case .hits: apple; case .mine: mine; case .both: both; case .builtIn: builtIn }
        let s = setup
        flow = Task {
            do {
                let mix = s.realSongs ? SongMix(genres: s.genres, eras: s.eras, theme: s.source == .hits ? s.theme : "", needsChorus: s.difficulty == .easy) : SongMix(genres: s.builtInGenres)
                do { pool = try await source.songs(for: mix) } catch let e as MusicError where e.tooFew && s.random && tries > 0 {
                    // A thin random mix rolls again on its own.
                    guard !Task.isCancelled else { return }
                    roll(); start(tries: tries - 1); return
                }
                guard !Task.isCancelled else { return }
                used = []
                newGame()
            } catch {
                guard !Task.isCancelled else { return }
                problem = error.localizedDescription
                go(.home)
            }
        }
    }
    func newGame() {
        let names = setup.names.enumerated().map { i, n in
            let t = n.trimmingCharacters(in: .whitespaces)
            return t.isEmpty ? "Player \(i + 1)" : t
        }
        game = Game(names: names, clip: setup.clip, perRound: setup.perRound, freeBall: setup.freeBall)
        match = nil; champion = nil
        go(.ready)
    }
    func home() { upcoming?.cancel(); go(.home) }

    /// Picks the next song and its look-alikes while the players read the screen, so it can start on time.
    private func cueNext(answers: Int) {
        var left = pool.filter { !used.contains($0.id) }
        if left.isEmpty { used = []; left = pool }
        guard let next = left.randomElement() else { return }
        used.insert(next.id)
        let source = source, pool = pool
        upcoming?.cancel()
        upcoming = Task {
            let library = await source.lookalikes(for: next, in: pool)
            try Task.checkCancellation()
            try await source.prepare(next)
            return Upcoming(tune: next, choices: Matching.choices(for: next, from: library, count: answers))
        }
    }

    /// 3, 2, 1, then sound. `then` runs the moment the music is heard.
    private func countIn(retry: Screen, clip: Double?, part: SongPart, limit: Double?, onStart: @escaping () -> Void, onLimit: @escaping () -> Void) {
        flow?.cancel()
        flow = Task {
            do {
                for n in [3, 2, 1] {
                    count = n; buzz(.light)
                    try await Task.sleep(for: .milliseconds(700))
                }
                guard let up = try await upcoming?.value else { return }
                try Task.checkCancellation()
                tune = up.tune; choices = up.choices
                let played = try await source.play(up.tune, clip: clip, part: part)
                missedChorus = part == .chorus && played != .chorus && setup.realSongs
                try Task.checkCancellation()
                startedAt = Date()
                onStart()
                guard let limit else { return }
                try await Task.sleep(for: .seconds(limit))
                onLimit()
            } catch {
                guard !Task.isCancelled else { return }
                problem = "\(error.localizedDescription) Skipping to another one."
                go(retry)
            }
        }
    }
    private func show(_ next: Screen) { withAnimation(.snappy(duration: 0.2)) { screen = next } }

    // MARK: Turns

    func playPick() {
        guard screen == .ready else { return }
        show(.countdown)
        countIn(retry: .ready, clip: game.current.clip, part: setup.difficulty.part, limit: Rules.pickLimit) { self.show(.pick) } onLimit: { self.pick(nil) }
    }
    func pick(_ t: Tune?) {
        guard screen == .pick, let tune else { return }
        finish(right: t?.id == tune.id, seconds: min(elapsed, Rules.pickLimit), free: false, picked: t?.title, typed: nil)
    }

    func playFree() {
        guard screen == .ready else { return }
        guess = ""
        show(.type)
        countIn(retry: .ready, clip: game.current.clip, part: setup.difficulty.part, limit: Rules.freeLimit) { self.guess = "" } onLimit: { self.lockIn(timeUp: true) }
    }
    func lockIn(timeUp: Bool = false) {
        let typed = guess.trimmingCharacters(in: .whitespaces)
        guard screen == .type, startedAt != nil, let tune, timeUp || !typed.isEmpty else { return }
        finish(right: Matching.accepts(typed, for: tune, among: pool + choices), seconds: min(elapsed, Rules.freeLimit), free: true, picked: nil, typed: typed)
    }

    private func finish(right: Bool, seconds: Double, free: Bool, picked: String?, typed: String?) {
        let player = game.current.id
        let points = game.record(right: right, seconds: seconds, free: free)
        outcome = Outcome(player: player, right: right, points: points, seconds: seconds, picked: picked, typed: typed)
        UINotificationFeedbackGenerator().notificationOccurred(right ? .success : .error)
        go(.reveal)
    }
    func countItAnyway() {
        guard let o = outcome, !o.right, o.typed?.isEmpty == false else { return }
        outcome?.points = game.overrule(seconds: o.seconds)
        outcome?.right = true
    }
    func toggleSong() {
        guard let tune else { return }
        if isPlaying { source.stop(); isPlaying = false; return }
        isPlaying = true
        flow = Task {
            do { try await source.play(tune, clip: nil, part: .start) } catch { if !Task.isCancelled { isPlaying = false; problem = error.localizedDescription } }
        }
    }
    func afterReveal() {
        guard screen == .reveal else { return }
        guard game.roundIsOver else { return go(.ready) }
        let last = game.isLastRound
        cutNote = nil
        roundResult = game.endRound()
        go(last ? .standings : .roundEnd)
    }

    // MARK: Rounds and bracket

    func cutClip(of player: Int?) {
        guard cutNote == nil else { return }
        guard let player else { cutNote = "Everyone was spared."; return }
        game.cutClip(of: player)
        cutNote = "\(name(player)) now hears \(game.players[player].clip.clipText)."
    }
    var mustChooseCut: Bool { roundResult.perk == .cutClip && cutNote == nil }
    func nextRound() { guard screen == .roundEnd, !mustChooseCut else { return }; game.nextRound(); go(.ready) }
    func startBracket() { match = game.bracket(); go(.matchReady) }
    func crownLeader() { champion = game.standings[0].id; go(.champion) }

    func playMatch() {
        guard screen == .matchReady, let m = match else { return }
        match?.newSong()
        show(.countdown)
        let final = m.stage == .final
        countIn(retry: .matchReady, clip: final ? game.clip : nil, part: final ? setup.difficulty.part : .start, limit: final ? Rules.pickLimit : nil) { self.show(.match) } onLimit: { self.endSong() }
    }
    func matchPick(side: Int, _ t: Tune) {
        guard screen == .match, let tune, match?.lockedOut[side] == false else { return }
        match?.pick(side: side, right: t.id == tune.id)
        UINotificationFeedbackGenerator().notificationOccurred(t.id == tune.id ? .success : .error)
        if match?.songWinner != nil || match?.songIsDead == true { endSong() }
    }
    func endSong() { guard screen == .match else { return }; matchSeconds = elapsed; go(.matchResult) }
    func afterMatch() {
        guard screen == .matchResult, let m = match else { return }
        if let c = m.champion { champion = c; return go(.champion) }
        if m.stage == .duel, let w = m.songWinner { match = m.final(survivor: w) }
        go(.matchReady)
    }

    /// Leaving the app mid-song puts that turn back to its ready screen.
    func interrupted() {
        switch screen {
        case .pick, .type: go(.ready)
        case .match: go(.matchReady)
        case .countdown: go(match == nil ? .ready : .matchReady)
        default: break
        }
    }
    private func buzz(_ s: UIImpactFeedbackGenerator.FeedbackStyle) { UIImpactFeedbackGenerator(style: s).impactOccurred() }
}

extension Double { var clipText: String { String(format: "%.1fs", self) } }
extension Int { var signed: String { (self < 0 ? "−" : self == 0 ? "" : "+") + abs(self).formatted() } }
