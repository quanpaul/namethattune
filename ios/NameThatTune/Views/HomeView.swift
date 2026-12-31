import SwiftUI

struct HomeView: View {
    @Environment(GameModel.self) private var m
    var body: some View {
        @Bindable var m = m
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Record { Circle().fill(Color.ink).frame(width: 12) }.frame(width: 230).frame(maxWidth: .infinity)
                VStack(alignment: .leading, spacing: -22) { Text("Name That"); Text("Tune") }.font(.title(52)).accessibilityElement(children: .ignore).accessibilityLabel("Name That Tune").accessibilityAddTraits(.isHeader)
                Text("One phone, two to eight friends. Hear a sliver of a song, name it fast, and trust nobody.").foregroundStyle(Color.soft)
                players
                Card(title: "Songs") {
                    Flow {
                        ForEach(SongSource.allCases, id: \.self) { x in
                            Button(x.rawValue) { m.setup.source = x; if m.setup.random { m.roll() } }.buttonStyle(Chip(on: m.setup.source == x))
                                .accessibilityAddTraits(m.setup.source == x ? .isSelected : [])
                        }
                    }
                    HStack {
                        Button { m.roll() } label: { Label(m.setup.random ? "Roll again" : "Random", systemImage: "dice.fill") }.buttonStyle(Chip(on: m.setup.random)).accessibilityIdentifier("random")
                        Spacer()
                        Toggle("Hide the picks", isOn: $m.setup.hidePicks).fixedSize()
                    }
                    if m.secretMix {
                        Text("The mix is a secret").font(.title(26))
                        Text("Random has chosen. You'll find out what it was when the game ends.").foregroundStyle(Color.soft)
                        Button("Choose it ourselves") { m.setup.random = false; m.setup.genres = []; m.setup.eras = []; m.setup.builtInGenres = [] }.font(.headline).frame(minHeight: 44)
                    } else if m.setup.realSongs {
                        if let note { Text(note).font(.subheadline).foregroundStyle(Color.soft) }
                        chips("Era", AppleMusic.eras.map(\.name), $m.setup.eras, any: false)
                        chips("Genre", GenreChoice.all.map(\.name), $m.setup.genres)
                        if m.setup.source == .hits {
                        Text("Or name a theme").font(.headline)
                        field("Songs a pirate would hum", $m.setup.theme)
                        Text(SongPicker.isAvailable ? "Your iPhone's AI picks songs to fit. A theme replaces the choices above." : "An artist, a mood, a movie. A theme replaces the choices above.")
                            .font(.subheadline).foregroundStyle(Color.soft)
                        }
                    } else {
                        if m.setup.random {
                            Text("This roll: \(m.mixName)").font(.headline)
                            Button("Use all 59 instead") { m.setup.random = false; m.setup.builtInGenres = [] }.font(.headline).frame(minHeight: 44)
                        }
                        Text("59 old melodies, no subscription needed. Genres and eras come with Apple Music.").font(.subheadline).foregroundStyle(Color.soft)
                    }
                }
                Card {
                    Stepper(value: $m.setup.clip, in: 0.5...6, step: 0.5) { row("Clip length", m.setup.clip.clipText) }
                    Stepper(value: $m.setup.perRound, in: 1...6) { row("Songs each per round", "\(m.setup.perRound)") }
                    Toggle("Free-ball", isOn: $m.setup.freeBall)
                }
            }
            .padding(20)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: 0).background(Color.sun, ignoresSafeAreaEdges: .top) }
        .safeAreaInset(edge: .bottom) { Button("Start the game") { m.start() }.buttonStyle(Chunky()).padding(.horizontal, 20).padding(.vertical, 8) }
    }

    private var note: String? {
        switch m.setup.source {
        case .mine: "Pulls at random from the songs saved on this iPhone. Leave everything unpicked to use them all."
        case .both: "Big hits from Apple Music, shuffled with the songs saved on this iPhone."
        default: nil
        }
    }
    private var players: some View {
        @Bindable var m = m
        return Card(title: "Who's playing") {
            ForEach(m.setup.names.indices, id: \.self) { i in
                HStack {
                    field("Player \(i + 1)", Binding(get: { i < m.setup.names.count ? m.setup.names[i] : "" }, set: { if i < m.setup.names.count { m.setup.names[i] = String($0.prefix(14)) } }))
                    if m.setup.names.count > 2 {
                        Button { m.setup.names.remove(at: i) } label: { Image(systemName: "xmark").frame(width: 44, height: 44) }.accessibilityLabel("Remove player \(i + 1)")
                    }
                }
            }
            if m.setup.names.count < 8 { Button("Add a player") { m.setup.names.append("") }.font(.headline).frame(minHeight: 44) }
        }
    }
    private func field(_ hint: String, _ text: Binding<String>) -> some View {
        TextField("", text: text, prompt: Text(hint).foregroundStyle(Color(hex: 0x94657A))).autocorrectionDisabled()
            .padding(.horizontal, 13).frame(minHeight: 48).background(.white, in: .rect(cornerRadius: 12)).overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.line, lineWidth: 2))
            .accessibilityLabel(hint)
    }
    private func row(_ a: String, _ b: String) -> some View { HStack { Text(a); Spacer(); Text(b).bold().monospacedDigit() } }
    private func chips(_ title: String, _ all: [String], _ on: Binding<Set<String>>, any: Bool = true) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline)
            Flow {
                if any { Button("Any") { m.setup.random = false; on.wrappedValue = [] }.buttonStyle(Chip(on: on.wrappedValue.isEmpty)) }
                ForEach(all, id: \.self) { x in
                    Button(x) { m.setup.random = false; on.wrappedValue = GenreChoice.toggle(x, in: on.wrappedValue) }.buttonStyle(Chip(on: on.wrappedValue.contains(x)))
                        .accessibilityAddTraits(on.wrappedValue.contains(x) ? .isSelected : [])
                }
            }
        }
    }
}

struct LoadingView: View {
    @Environment(GameModel.self) private var m
    var body: some View {
        VStack(spacing: 24) {
            Record { EmptyView() }.frame(width: 220)
            Text("Digging through the crates").font(.title(30)).multilineTextAlignment(.center)
            Button("Cancel") { m.home() }.frame(minHeight: 44)
        }.padding(20)
    }
}
