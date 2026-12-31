import SwiftUI

struct ScoreRows: View {
    let rows: [(name: String, note: String, value: String)]
    var body: some View {
        VStack(spacing: 0) {
            ForEach(rows.indices, id: \.self) { i in
                if i > 0 { Divider().overlay(Color.line) }
                HStack(alignment: .firstTextBaseline) {
                    Text("\(i + 1)").frame(width: 26, alignment: .leading)
                    VStack(alignment: .leading) { Text(rows[i].name); if !rows[i].note.isEmpty { Text(rows[i].note).font(.footnote).foregroundStyle(Color.soft) } }
                    Spacer()
                    Text(rows[i].value).bold().monospacedDigit()
                }.padding(.vertical, 11)
            }
        }
    }
}

extension GameModel {
    var standingRows: [(name: String, note: String, value: String)] {
        game.standings.map { p in
            let notes = [p.answers < Rules.answers ? "\(p.answers) answers to choose from" : "", p.clip < game.clip ? "\(p.clip.clipText) clips" : ""].filter { !$0.isEmpty }
            return (p.name, notes.joined(separator: ", "), p.score.formatted())
        }
    }
}

struct RoundEndView: View {
    @Environment(GameModel.self) private var m
    var body: some View {
        let r = m.roundResult
        Page {
            Spacer()
            VStack(alignment: .leading, spacing: 2) {
                Text("Round \(m.game.round)").foregroundStyle(Color.soft)
                Text(r.winner.map { "\(m.name($0)) takes it" } ?? "A silent round").font(.title(40))
            }
            Card { ScoreRows(rows: m.game.roundTable().map { (m.name($0.player), "", $0.points.signed) }) }
            Card(title: r.winner == nil ? "No perk" : "The perk") {
                switch (r.winner, r.perk) {
                case let (w?, .fewerAnswers?):
                    Text("\(m.name(w)) now picks from \(m.game.players[w].answers) answers instead of \(m.game.players[w].answers + Rules.perkRemoves).")
                case let (w?, .cutClip?):
                    Text("Two in a row. \(m.name(w)) can shave 0.1s off someone's clips.")
                    if let note = m.cutNote { Text(note).bold() } else {
                        Flow {
                            ForEach(m.game.players.filter { $0.id != w }) { p in Button("\(p.name), \(p.clip.clipText)") { m.cutClip(of: p.id) }.buttonStyle(Chip()).accessibilityIdentifier("cut") }
                            Button("Spare everyone") { m.cutClip(of: nil) }.buttonStyle(Chip())
                        }
                    }
                default: Text("Nobody scored, so nobody earns a perk.")
                }
            }
            Spacer()
        } actions: {
            Button(m.game.round == 2 ? "On to the final round" : "Start round \(m.game.round + 1)") { m.nextRound() }.buttonStyle(Chunky()).disabled(m.mustChooseCut).accessibilityIdentifier("nextRound")
        }
    }
}

struct StandingsView: View {
    @Environment(GameModel.self) private var m
    var body: some View {
        let b = m.game.bracket(), lead = m.name(b.leader)
        Page {
            Spacer()
            VStack(alignment: .leading, spacing: 2) { Text("After three rounds").foregroundStyle(Color.soft); Text("\(lead) leads").font(.title(40)) }
            Card { ScoreRows(rows: m.standingRows) }
            Card(title: "Settle it with a bracket?") {
                Text(b.stage == .duel ? "\(m.name(b.pair[0])) and \(m.name(b.pair[1])) fight a death match. The survivor plays \(lead) for the crown."
                                      : "\(m.name(b.pair[1])) gets one last shot at \(lead) for the crown.")
            }
            Spacer()
        } actions: {
            Button(b.stage == .duel ? "Start the death match" : "Start the final") { m.startBracket() }.buttonStyle(Chunky()).accessibilityIdentifier("bracket")
            Button("Crown \(lead) now") { m.crownLeader() }.buttonStyle(Plain())
        }
    }
}

struct MatchReadyView: View {
    @Environment(GameModel.self) private var m
    var body: some View {
        if let x = m.match {
            let final = x.stage == .final
            Page {
                Spacer()
                VStack(alignment: .leading, spacing: 2) {
                    Text(final ? "The final" : "Death match").foregroundStyle(Color.soft)
                    Text("\(m.name(x.pair[0])) against \(m.name(x.pair[1]))").font(.title(38))
                }
                Card {
                    Text((final ? "Normal rules: a \(m.game.clip.clipText) clip. \(m.setup.difficulty.clipNote) First to \(Rules.finalWins) takes the crown."
                                : "The song starts at the beginning and keeps playing until someone names it. One song decides it.") + " A wrong pick locks you out of that song.")
                    if final { Text("\(x.wins[0]) to \(x.wins[1])").font(.title(36)) }
                }
                Text("Lay the phone flat between you. \(m.name(x.pair[0])) takes the top edge, \(m.name(x.pair[1])) takes the bottom.").foregroundStyle(Color.soft)
                Spacer()
            } actions: { Button("Both ready") { m.playMatch() }.buttonStyle(Chunky()).accessibilityIdentifier("bothReady") }
        }
    }
}

struct MatchView: View {
    @Environment(GameModel.self) private var m
    var body: some View {
        if let x = m.match {
            VStack(spacing: 0) {
                side(0, x).rotationEffect(.degrees(180))
                HStack {
                    Text(x.stage == .final ? "Final, \(x.wins[0]) to \(x.wins[1])" : "Death match")
                    Spacer()
                    Button("New song") { m.endSong() }.underline().frame(minHeight: 44)
                }.font(.subheadline.weight(.semibold)).foregroundStyle(.white).padding(.horizontal, 20).background(Color.ink)
                side(1, x)
            }
        }
    }
    private func side(_ k: Int, _ x: Match) -> some View {
        let out = x.lockedOut[k]
        return VStack(spacing: 10) {
            Text(out ? "\(m.name(x.pair[k])), locked out" : m.name(x.pair[k])).font(.headline)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 9), GridItem(.flexible())], spacing: 9) {
                ForEach(m.choices) { t in
                    Text(t.title).font(.headline).multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.7).padding(8)
                        .frame(maxWidth: .infinity, minHeight: 84, maxHeight: 84).background(Color.card, in: .rect(cornerRadius: 15)).contentShape(.rect)
                        // Fires on touch-down, so two people can press at once.
                        .gesture(DragGesture(minimumDistance: 0).onChanged { _ in m.matchPick(side: k, t) })
                        .accessibilityElement(children: .combine).accessibilityAddTraits(.isButton).accessibilityAction { m.matchPick(side: k, t) }
                        .accessibilityIdentifier(m.testing && t.id == m.tune?.id ? "right\(k)" : "wrong\(k)")
                }
            }.opacity(out ? 0.45 : 1).allowsHitTesting(!out)
        }.padding(14).frame(maxHeight: .infinity)
    }
}

struct MatchResultView: View {
    @Environment(GameModel.self) private var m
    var body: some View {
        if let x = m.match, let t = m.tune {
            Page {
                Spacer()
                VStack(alignment: .leading, spacing: 2) { Text("It was").foregroundStyle(Color.soft); Text(t.title).font(.title(38)); Text(t.detail).foregroundStyle(Color.soft) }
                Card(title: x.songWinner.map { "\(m.name(x.pair[$0])) got it in " + String(format: "%.2fs", m.matchSeconds) } ?? "Nobody got it") { Text(message(x)) }
                Spacer()
            } actions: {
                Button(x.songWinner == nil ? "Play another" : x.stage == .duel ? "On to the final" : x.champion != nil ? "Crown the winner" : "Next song") { m.afterMatch() }.buttonStyle(Chunky()).accessibilityIdentifier("afterMatch")
            }
        }
    }
    private func message(_ x: Match) -> String {
        guard let w = x.songWinner else { return "Same two players, new song." }
        if x.stage == .duel { return "\(m.name(x.pair[w])) survives and plays \(m.name(x.leader)) next. \(m.name(x.pair[1 - w])) is out." }
        if x.champion != nil { return "That decides it." }
        return "\(m.name(x.pair[0])) \(x.wins[0]), \(m.name(x.pair[1])) \(x.wins[1]). First to \(Rules.finalWins)."
    }
}

struct ChampionView: View {
    @Environment(GameModel.self) private var m
    var body: some View {
        Page {
            Spacer()
            Record { Image(systemName: "crown.fill").font(.system(size: 34)) }.frame(width: 230).frame(maxWidth: .infinity)
            VStack(spacing: 2) { Text("The champion is"); Text(m.champion.map(m.name) ?? "").font(.title(54)).minimumScaleFactor(0.5).multilineTextAlignment(.center).accessibilityIdentifier("champion") }.frame(maxWidth: .infinity)
            if m.secretMix { Text("The secret mix was \(m.mixName)").font(.headline).frame(maxWidth: .infinity) }
            Card(title: "Points after three rounds") { ScoreRows(rows: m.standingRows) }
            Spacer()
        } actions: {
            Button("Play again") { m.newGame() }.buttonStyle(Chunky())
            Button("Change players or songs") { m.home() }.buttonStyle(Plain())
        }
    }
}
