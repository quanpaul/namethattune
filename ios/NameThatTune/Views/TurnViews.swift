import SwiftUI

struct ReadyView: View {
    @Environment(GameModel.self) private var m
    @State private var askQuit = false
    var body: some View {
        let g = m.game, p = g.current
        Page {
            HStack {
                Text("Round \(g.round) of \(Rules.rounds), song \(g.lap) of \(g.perRound)").foregroundStyle(Color.soft)
                Spacer()
                Button("End game") { askQuit = true }.underline().frame(minHeight: 44)
            }.font(.subheadline)
            Spacer()
            VStack(alignment: .leading, spacing: 2) { Text("Pass the phone to"); Text(p.name).font(.title(46)) }
            HStack(spacing: 8) { fact(p.clip.clipText, "of music"); fact("\(p.answers)", "answers"); fact(p.score.formatted(), "points") }
            Text("\(m.setup.difficulty.clipNote) Points drop every moment you wait.").foregroundStyle(Color.soft)
            Spacer()
        } actions: {
            Button { m.playPick() } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(g.freeBall ? "Pick from \(p.answers) answers" : "I'm ready")
                    if g.freeBall { Text("Up to 1,000 points, nothing to lose").font(.callout.weight(.medium)) }
                }
            }.buttonStyle(Chunky(leading: g.freeBall)).accessibilityIdentifier("ready")
            if g.freeBall {
                Button { m.playFree() } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Free-ball it")
                        Text("Type the title yourself. Right doubles the points, wrong takes them off your score.").font(.callout.weight(.medium)).multilineTextAlignment(.leading)
                    }
                }.buttonStyle(Chunky(face: .ink, edge: Color(hex: 0x220716), leading: true)).accessibilityIdentifier("freeball")
            }
        }
        .confirmationDialog("End this game?", isPresented: $askQuit, titleVisibility: .visible) { Button("End game", role: .destructive) { m.home() } }
    }
    private func fact(_ n: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(n).font(.title(28)).lineLimit(1).minimumScaleFactor(0.5)
            Text(label).font(.footnote).foregroundStyle(Color.soft)
        }.frame(maxWidth: .infinity).padding(.vertical, 14).padding(.horizontal, 4).background(Color.card, in: .rect(cornerRadius: 18))
    }
}

struct CountdownView: View {
    @Environment(GameModel.self) private var m
    var body: some View {
        VStack(spacing: 6) {
            Text(m.match == nil ? "\(m.game.current.name), listen closely" : "Hands ready")
            Text("\(m.count)").font(.title(150)).contentTransition(.numericText())
        }
    }
}

/// The record with the points ticking down on it, and a bar underneath.
struct Clock: View {
    @Environment(GameModel.self) private var m
    let limit: Double, size: CGFloat
    var body: some View {
        TimelineView(.animation) { _ in
            let running = m.startedAt != nil
            VStack(spacing: 14) {
                Record { Text(running ? "\(Rules.clock(m.elapsed, limit: limit))" : "\(m.count)").font(.custom("Shrikhand-Regular", fixedSize: size * 0.115)).monospacedDigit() }.frame(width: size)
                Capsule().fill(.white.opacity(0.5)).frame(height: 10).overlay(alignment: .leading) {
                    GeometryReader { g in Capsule().fill(Color.hot).frame(width: g.size.width * max(0, 1 - (running ? m.elapsed : 0) / limit)) }
                }
            }
        }
        .accessibilityElement(children: .ignore).accessibilityLabel("Points ticking down")
    }
}

struct PickView: View {
    @Environment(GameModel.self) private var m
    var body: some View {
        VStack(spacing: 14) {
            Clock(limit: Rules.pickLimit, size: 170)
            ScrollView {
                VStack(spacing: 9) {
                    ForEach(m.choices) { t in
                        Button { m.pick(t) } label: { Text(t.title).multilineTextAlignment(.leading).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading) }
                            .buttonStyle(Plain()).accessibilityIdentifier(m.testing && t.id == m.tune?.id ? "right" : "choice")
                    }
                }
            }.scrollBounceBehavior(.basedOnSize)
        }.padding(20)
    }
}

struct TypeView: View {
    @Environment(GameModel.self) private var m
    @FocusState private var typing: Bool
    var body: some View {
        @Bindable var m = m
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Clock(limit: Rules.freeLimit, size: 130)
                Text(m.startedAt == nil ? "Get ready, \(m.game.current.name)" : "What is it?").font(.headline)
                TextField("", text: $m.guess, prompt: Text("Name that tune").foregroundStyle(Color(hex: 0x94657A)))
                    .font(.title3).autocorrectionDisabled().submitLabel(.done).focused($typing)
                    .padding(.horizontal, 14).frame(minHeight: 56).background(.white, in: .rect(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.ink, lineWidth: 2))
                    .onSubmit { m.lockIn(); if m.screen == .type { typing = true } }.accessibilityIdentifier("guess")
                Button("Lock it in") { m.lockIn() }.buttonStyle(Chunky()).disabled(m.startedAt == nil)
                Text("Close spelling counts. The points shown are what you win twice over, or lose.").font(.subheadline).foregroundStyle(Color.soft)
            }.padding(20)
        }
        .onAppear { typing = true }
    }
}

struct RevealView: View {
    @Environment(GameModel.self) private var m
    var body: some View {
        if let o = m.outcome, let t = m.tune {
            Page {
                Spacer()
                if let art = t.artwork {
                    AsyncImage(url: art) { $0.resizable() } placeholder: { Color.card }.aspectRatio(1, contentMode: .fit).frame(maxWidth: 190).clipShape(.rect(cornerRadius: 16)).accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(verdict(o)).font(.headline).foregroundStyle(o.right ? Color.good : .bad)
                    Text(t.title).font(.title(36)).minimumScaleFactor(0.6)
                    Text(t.detail).foregroundStyle(Color.soft)
                    if m.missedChorus { Text("This song's chorus isn't known yet, so it played from the start.").font(.subheadline).foregroundStyle(Color.soft) }
                }
                Card {
                    Text(o.points.signed).font(.title(42)).accessibilityIdentifier("points")
                    Text("\(m.name(o.player)) has \(m.game.players[o.player].score.formatted()) points").foregroundStyle(Color.soft)
                }
                if o.typed?.isEmpty == false, !o.right { Button("Close enough, count it") { m.countItAnyway() }.buttonStyle(Plain()) }
                Button { m.toggleSong() } label: { Label(m.isPlaying ? "Stop the song" : "Hear it from the top", systemImage: m.isPlaying ? "pause.fill" : "play.fill") }.buttonStyle(Plain())
                if let link = t.link { Link("Open in Apple Music", destination: link).font(.headline).underline().frame(maxWidth: .infinity, minHeight: 44) }
                Spacer()
            } actions: {
                Button(m.game.roundIsOver ? "See the round results" : "Next player") { m.afterReveal() }.buttonStyle(Chunky()).accessibilityIdentifier("next")
            }
        }
    }
    private func verdict(_ o: GameModel.Outcome) -> String {
        if o.right { return "Got it in " + String(format: "%.2fs", o.seconds) }
        if let t = o.typed, !t.isEmpty { return "Not “\(t)”" }
        if let p = o.picked { return "Not \(p)" }
        return "Out of time"
    }
}
