import XCTest
@testable import NameThatTune

@MainActor
final class RulesTests: XCTestCase {
    let library = BuiltInTunes().tunes
    func tune(_ id: String) -> Tune { library.first { $0.id == id }! }
    func accepts(_ g: String, _ id: String) -> Bool { Matching.accepts(g, for: tune(id), among: library) }

    func game(_ n: Int) -> Game { Game(names: (0..<n).map { "P\($0)" }, clip: 2, perRound: 2, freeBall: true) }
    func playRound(_ g: inout Game, best: Int) {
        while !g.roundIsOver { g.record(right: true, seconds: g.current.id == best ? 1 : 5 + Double(g.current.id)) }
    }

    func testPoints() {
        XCTAssertEqual(Rules.pickPoints(right: true, seconds: 0), 1000)
        XCTAssertEqual(Rules.pickPoints(right: true, seconds: 15), 200)
        XCTAssertEqual(Rules.pickPoints(right: false, seconds: 0), 0)
        XCTAssertEqual(Rules.freePoints(right: true, seconds: 0), 2000)
        XCTAssertEqual(Rules.freePoints(right: false, seconds: 0), -1000)
        XCTAssertEqual(Rules.freePoints(right: false, seconds: 30), -200)
    }
    func testSameWinnerTwiceEarnsTheCut() {
        var g = game(3)
        playRound(&g, best: 0)
        var r = g.endRound(); XCTAssertEqual(r.winner, 0); XCTAssertEqual(r.perk, .fewerAnswers); XCTAssertEqual(g.players[0].answers, 4)
        g.nextRound(); playRound(&g, best: 0)
        r = g.endRound(); XCTAssertEqual(r.perk, .cutClip); XCTAssertEqual(g.players[0].answers, 4)
        g.cutClip(of: 1); XCTAssertEqual(g.players[1].clip, 1.9)
        g.nextRound(); playRound(&g, best: 1)
        r = g.endRound(); XCTAssertEqual(r.winner, 1); XCTAssertNil(r.perk)
        XCTAssertEqual(g.bracket(), Match(stage: .duel, pair: [1, 2], leader: 0))
    }
    func testNewWinnerInRoundTwoGetsFewerAnswers() {
        var g = game(3)
        playRound(&g, best: 0); _ = g.endRound(); g.nextRound(); playRound(&g, best: 2)
        let r = g.endRound(); XCTAssertEqual(r.winner, 2); XCTAssertEqual(r.perk, .fewerAnswers); XCTAssertEqual(g.players[2].answers, 4)
    }
    func testSilentRoundAndTwoPlayers() {
        var g = game(2)
        while !g.roundIsOver { g.record(right: false, seconds: 1) }
        let r = g.endRound(); XCTAssertNil(r.winner); XCTAssertNil(r.perk)
        XCTAssertEqual(g.bracket().stage, .final)
        for _ in 0..<40 { g.cutClip(of: 0) }
        XCTAssertEqual(g.players[0].clip, 0.2)
    }
    func testOverrule() {
        var g = game(2)
        g.record(right: false, seconds: 0, free: true); XCTAssertEqual(g.players[0].score, -1000)
        XCTAssertEqual(g.overrule(seconds: 0), 2000); XCTAssertEqual(g.players[0].score, 2000)
    }
    func testMatch() {
        var m = Match(stage: .duel, pair: [1, 2], leader: 0)
        m.pick(side: 0, right: false); m.pick(side: 0, right: true); XCTAssertNil(m.songWinner)
        m.pick(side: 1, right: true); XCTAssertEqual(m.songWinner, 1)
        var f = m.final(survivor: 1); XCTAssertEqual(f.pair, [0, 2])
        f.pick(side: 1, right: true); f.newSong(); XCTAssertNil(f.champion); f.pick(side: 1, right: true); XCTAssertEqual(f.champion, 2)
        f.newSong(); f.pick(side: 0, right: false); f.pick(side: 1, right: false); XCTAssertTrue(f.songIsDead)
    }
    func testForgivingSpelling() {
        for (g, id) in [("twinkel twinkle litle star", "twinkle"), ("Beethovens 5th", "fifth"), ("bethoven fifth simphony", "fifth"), ("fer elise", "elise"), ("deck halls", "halls"), ("old mcdonald", "macdonald"),
                        ("the entertaner", "entertainer"), ("star spangeled banner", "banner"), ("o come all yee faithfull", "faithful"), ("mountain king", "hall"), ("frere jaques", "jacques"), ("jingel bells", "jingle"), ("silent nite", "silent")] {
            XCTAssertTrue(accepts(g, id), "\(g) should count for \(id)")
        }
        for (g, id) in [("christmas", "tree"), ("star", "twinkle"), ("star", "banner"), ("the", "saints"), ("", "row"), ("joy to the world", "ode"), ("ode to joy", "joy"), ("old", "macdonald"), ("america the beautiful", "mycountry")] {
            XCTAssertFalse(accepts(g, id), "\(g) should not count for \(id)")
        }
        for t in library { XCTAssertTrue(accepts(t.title, t.id), t.title); for o in library where o.id != t.id { XCTAssertFalse(accepts(t.title, o.id), "\(t.title) passes for \(o.title)") } }
    }
    func testStoreTitles() {
        XCTAssertEqual(Tune.cleanTitle("Stayin' Alive (From \"Saturday Night Fever\") [Remastered]"), "Stayin' Alive")
        XCTAssertEqual(Tune.cleanTitle("Under Pressure (feat. David Bowie) - Remastered 2011"), "Under Pressure")
        XCTAssertEqual(Tune.cleanTitle("(I Can't Get No) Satisfaction"), "(I Can't Get No) Satisfaction")
        XCTAssertEqual(Tune.cleanTitle("Anti-Hero"), "Anti-Hero")
        XCTAssertTrue(Matching.accepts("satisfaction", for: Tune(id: "1", title: "(I Can't Get No) Satisfaction"), among: []))
        XCTAssertTrue(Matching.accepts("bohemian rapsody", for: Tune(id: "1", title: "Bohemian Rhapsody"), among: []))
    }
    func testGenreChoices() {
        let girls = "Girl Singers Only (All Genres)", boys = "Boy Singers Only (All Genres)"
        XCTAssertEqual(GenreChoice.toggle("Metal", in: ["Rock"]), ["Rock", "Metal"])
        XCTAssertEqual(GenreChoice.toggle("Rock", in: ["Rock"]), [])
        XCTAssertEqual(GenreChoice.toggle(girls, in: ["Rock", "Metal"]), [girls])
        XCTAssertEqual(GenreChoice.toggle(boys, in: [girls]), [boys])
        XCTAssertEqual(GenreChoice.toggle("Rap", in: [girls]), ["Rap"])
        XCTAssertEqual(GenreChoice.toggle("80s", in: ["70s"]), ["70s", "80s"])
        for list in [Singer.girls, Singer.boys] {
            XCTAssertEqual(Set(list.map(\.name)).count, list.count)
            for era in stride(from: 1970, through: 2020, by: 10) { XCTAssertGreaterThanOrEqual(list.filter { $0.from <= era && era <= $0.to }.count, 9, "\(era)") }
        }
        XCTAssertTrue(Set(Singer.girls.map(\.name)).isDisjoint(with: Singer.boys.map(\.name)))
    }
    func testHitList() {
        let hits = HitList.shared
        for g in GenreChoice.all.map(\.name) {
            for e in AppleMusic.eras.map(\.name) { XCTAssertGreaterThanOrEqual(hits.songs[g]?[e]?.count ?? 0, 5, "\(g) \(e)") }
        }
        let dealt = hits.deal(SongMix(genres: ["Country", "Rock"], eras: ["80s"]), count: 40)
        XCTAssertEqual(dealt.count, 40)
        XCTAssertEqual(Set(dealt.map { HitList.key($0.title, $0.artist) }).count, 40)
        XCTAssertTrue(dealt.allSatisfy { (1980..<1990).contains($0.year ?? 1985) })
        XCTAssertGreaterThan(hits.deal(SongMix(), count: 48).count, 47)
    }
    func testOwnLibraryFits() {
        func fits(_ t: Tune, _ g: Set<String>, _ e: Set<String>) -> Bool { MyMusic.fits(t, SongMix(genres: g, eras: e)) }
        // A remaster date shouldn't move a song the hit list knows.
        let queen = Tune(id: "1", title: "Another One Bites the Dust", artist: "Queen", genre: "Rock", year: 2011)
        XCTAssertTrue(fits(queen, ["Rock"], ["80s"])); XCTAssertFalse(fits(queen, [], ["10s"])); XCTAssertFalse(fits(queen, ["Country"], []))
        let unknown = Tune(id: "2", title: "Song Nobody Charted", artist: "Dolly Parton", genre: "Country", year: 1975)
        XCTAssertTrue(fits(unknown, ["Country"], ["70s"])); XCTAssertTrue(fits(unknown, ["Girl Singers Only (All Genres)"], [])); XCTAssertFalse(fits(unknown, ["Boy Singers Only (All Genres)"], []))
        XCTAssertTrue(fits(Tune(id: "3", title: "No Tags At All"), [], []))
    }
    func testChoices() {
        for t in library {
            let c = Matching.choices(for: t, from: library, count: 6)
            XCTAssertEqual(c.count, 6); XCTAssertEqual(Set(c.map(\.id)).count, 6); XCTAssertTrue(c.contains(t))
        }
        let queen = (0..<9).map { Tune(id: "q\($0)", title: "Queen Song \($0)", artist: "Queen", genre: "Rock", year: 1978) } + (0..<9).map { Tune(id: "x\($0)", title: "Other \($0)", artist: "A\($0)", genre: "Rock", year: 1979) }
        let c = Matching.choices(for: queen[0], from: queen, count: 6)
        XCTAssertEqual(c.filter { $0.artist == "Queen" }.count, 4, "three decoys at most from the same artist")
    }
    func testEveryTuneMakesSound() throws {
        let scores = try JSONDecoder().decode([BuiltInTunes.Score].self, from: Data(contentsOf: Bundle(for: GameModel.self).url(forResource: "songs", withExtension: "json")!))
        for s in scores {
            let x = Synth.render(s, clip: 1, part: .random)
            XCTAssertEqual(x.count, Int(Synth.rate))
            let rms = sqrt(x.reduce(0) { $0 + $1 * $1 } / Float(x.count))
            XCTAssertGreaterThan(rms, 0.03, s.id); XCTAssertLessThanOrEqual(x.map(abs).max()!, 1, s.id)
            let end = Synth.render(s, clip: 1, part: .ending)
            XCTAssertGreaterThan(end.map(abs).max()!, 0.05, s.id)
        }
    }
    func testDifficultyPicksThePart() {
        for _ in 0..<200 {
            let hard = SongPart.random.place(length: 200, clip: 2, chorus: 50)
            XCTAssertTrue((19...140).contains(hard.seconds))
            let end = SongPart.ending.place(length: 200, clip: 6, chorus: 50)
            XCTAssertTrue((172...188).contains(end.seconds))
            XCTAssertLessThanOrEqual(SongPart.ending.place(length: 50, clip: 6, chorus: nil).seconds, 38)
        }
        XCTAssertEqual(SongPart.start.place(length: 200, clip: 2, chorus: 50).seconds, 0)
        var easy = SongPart.chorus.place(length: 200, clip: 2, chorus: 50); XCTAssertEqual(easy.seconds, 50); XCTAssertEqual(easy.part, .chorus)
        easy = SongPart.chorus.place(length: 200, clip: 2, chorus: nil); XCTAssertEqual(easy.seconds, 0); XCTAssertEqual(easy.part, .start)
        XCTAssertEqual(Setup().difficulty, .hard)
    }
    func testChorusTimes() {
        let c = ChorusTimes.shared
        XCTAssertGreaterThan(c.songs.count, 1900); XCTAssertGreaterThan(c.songs.values.filter(\.sure).count, 1200)
        XCTAssertTrue(c.songs.values.allSatisfy { $0.start >= 0 && $0.start < $0.length - 6 })
        // Store titles carry extra words, and another cut of the song has its chorus elsewhere.
        XCTAssertEqual(c.start(title: "Livin' On a Prayer (Remastered)", artist: "Bon Jovi", length: 249) ?? 0, 97, accuracy: 3)
        XCTAssertNil(c.start(title: "Livin' On a Prayer", artist: "Bon Jovi", length: 300)); XCTAssertNil(c.start(title: "Song Nobody Charted", artist: "Nobody", length: 200))
        for g in GenreChoice.all.map(\.name) {
            for e in AppleMusic.eras.map(\.name) {
                let mix = SongMix(genres: [g], eras: [e]), easy = SongMix(genres: [g], eras: [e], needsChorus: true)
                XCTAssertGreaterThanOrEqual(HitList.shared.deal(easy, count: 48).count, min(SongMix.enough, HitList.shared.deal(mix, count: 48).count), "\(g) \(e)")
            }
        }
        let easy = HitList.shared.deal(SongMix(eras: ["80s"], needsChorus: true), count: 48)
        XCTAssertEqual(easy.count, 48); XCTAssertTrue(easy.allSatisfy { c.entry($0.title, $0.artist)?.sure == true })
    }
}
