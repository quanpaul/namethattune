import Foundation

enum Rules {
    static let rounds = 3, answers = 6, minAnswers = 3, perkRemoves = 2, duelAnswers = 4
    static let cut = 0.1, minClip = 0.2
    static let pickLimit = 15.0, freeLimit = 30.0
    static let top = 1000.0, bottom = 200.0
    static let finalWins = 2

    static func clock(_ seconds: Double, limit: Double) -> Int {
        Int((top - (top - bottom) * min(1, max(0, seconds) / limit)).rounded())
    }
    static func pickPoints(right: Bool, seconds: Double) -> Int { right && seconds <= pickLimit ? clock(seconds, limit: pickLimit) : 0 }
    /// Free-ball: right doubles the clock, wrong costs you the clock.
    static func freePoints(right: Bool, seconds: Double) -> Int { clock(seconds, limit: freeLimit) * (right ? 2 : -1) }
}

struct Player: Identifiable, Equatable {
    let id: Int
    let name: String
    var clip: Double
    var answers = Rules.answers
    var score = 0, right = 0
    var seconds = 0.0
}

/// The rules of the game. Knows nothing about screens or sound.
struct Game {
    enum Perk { case fewerAnswers, cutClip }
    struct Turn { let round: Int, player: Int; var points: Int; var seconds: Double? }

    var players: [Player]
    let clip: Double, perRound: Int, freeBall: Bool
    private(set) var round = 1, turn = 0
    private(set) var log: [Turn] = []
    private(set) var roundWinners: [Int?] = []

    init(names: [String], clip: Double, perRound: Int, freeBall: Bool) {
        players = names.enumerated().map { Player(id: $0.offset, name: $0.element, clip: clip) }
        self.clip = clip; self.perRound = perRound; self.freeBall = freeBall
    }

    var current: Player { players[turn % players.count] }
    var lap: Int { turn / players.count + 1 }
    var roundIsOver: Bool { turn >= players.count * perRound }
    var isLastRound: Bool { round == Rules.rounds }

    @discardableResult
    mutating func record(right: Bool, seconds: Double, free: Bool = false) -> Int {
        let i = current.id
        let points = free ? Rules.freePoints(right: right, seconds: seconds) : Rules.pickPoints(right: right, seconds: seconds)
        players[i].score += points
        if right { players[i].right += 1; players[i].seconds += seconds }
        log.append(Turn(round: round, player: i, points: points, seconds: right ? seconds : nil))
        turn += 1
        return points
    }

    /// The table decides a typed answer that was marked wrong should count.
    mutating func overrule(seconds: Double) -> Int {
        guard let last = log.last else { return 0 }
        let points = Rules.freePoints(right: true, seconds: seconds)
        players[last.player].score += points - last.points
        players[last.player].right += 1
        players[last.player].seconds += seconds
        log[log.count - 1].points = points
        log[log.count - 1].seconds = seconds
        return points
    }

    func roundTable() -> [(player: Int, points: Int)] {
        players.map { p -> (Int, Int, Double) in
            let mine = log.filter { $0.round == round && $0.player == p.id }
            return (p.id, mine.reduce(0) { $0 + $1.points }, mine.reduce(0) { $0 + ($1.seconds ?? Rules.pickLimit) })
        }
        .sorted { ($1.1, $0.2, $0.0) < ($0.1, $1.2, $1.0) }
        .map { ($0.0, $0.1) }
    }

    var standings: [Player] {
        players.sorted { ($1.score, $1.right, $0.seconds, $0.id) < ($0.score, $0.right, $1.seconds, $1.id) }
    }

    /// Settles the round: who won it and what they earn.
    mutating func endRound() -> (winner: Int?, perk: Perk?) {
        let first = roundTable()[0]
        let winner = first.points > 0 ? first.player : nil
        roundWinners.append(winner)
        guard let winner, !isLastRound else { return (winner, nil) }
        if round == 2, roundWinners[0] == winner { return (winner, .cutClip) }
        players[winner].answers = max(Rules.minAnswers, players[winner].answers - Rules.perkRemoves)
        return (winner, .fewerAnswers)
    }

    mutating func cutClip(of player: Int) {
        players[player].clip = max(Rules.minClip, ((players[player].clip - Rules.cut) * 10).rounded() / 10)
    }
    mutating func nextRound() { round += 1; turn = 0 }

    /// The bottom two duel, then the survivor meets the leader. Two players go straight to the final.
    func bracket() -> Match {
        let s = standings.map(\.id)
        return s.count < 3 ? Match(stage: .final, pair: [s[0], s[1]], leader: s[0])
                           : Match(stage: .duel, pair: [s[s.count - 2], s[s.count - 1]], leader: s[0])
    }
}

/// A head-to-head on one phone: either the death match or the final.
struct Match: Equatable {
    enum Stage { case duel, final }
    let stage: Stage
    let pair: [Int]
    let leader: Int
    var wins = [0, 0]
    /// For the song being played: a wrong pick locks that side out.
    var lockedOut = [false, false]
    var songWinner: Int?

    var songIsDead: Bool { lockedOut[0] && lockedOut[1] }
    var champion: Int? { stage == .final ? wins.firstIndex { $0 >= Rules.finalWins }.map { pair[$0] } : nil }

    mutating func newSong() { lockedOut = [false, false]; songWinner = nil }
    mutating func pick(side: Int, right: Bool) {
        guard songWinner == nil, !lockedOut[side] else { return }
        if right { songWinner = side; if stage == .final { wins[side] += 1 } } else { lockedOut[side] = true }
    }
    func final(survivor side: Int) -> Match { Match(stage: .final, pair: [leader, pair[side]], leader: leader) }
}
