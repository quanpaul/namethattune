import SwiftUI

@main
struct NameThatTuneApp: App {
    @State private var model = GameModel()
    @Environment(\.scenePhase) private var phase
    var body: some Scene {
        WindowGroup {
            RootView().environment(model).foregroundStyle(Color.ink).tint(.hot).preferredColorScheme(.light)
                .onChange(of: phase) { _, p in if p == .background { model.interrupted() } }
        }
    }
}

struct RootView: View {
    @Environment(GameModel.self) private var m
    var body: some View {
        @Bindable var m = m
        ZStack {
            Backdrop()
            Group {
                switch m.screen {
                case .home: HomeView()
                case .loading: LoadingView()
                case .ready: ReadyView()
                case .countdown: CountdownView()
                case .pick: PickView()
                case .type: TypeView()
                case .reveal: RevealView()
                case .roundEnd: RoundEndView()
                case .standings: StandingsView()
                case .matchReady: MatchReadyView()
                case .match: MatchView()
                case .matchResult: MatchResultView()
                case .champion: ChampionView()
                }
            }
            .transition(.opacity)
        }
        .alert("Hang on", isPresented: Binding(get: { m.problem != nil }, set: { if !$0 { m.problem = nil } })) { Button("OK") {} } message: { Text(m.problem ?? "") }
    }
}

/// Scrolls when the text is large, and pins the main buttons to the bottom.
struct Page<Content: View, Actions: View>: View {
    @ViewBuilder var content: Content
    @ViewBuilder var actions: Actions
    var body: some View {
        GeometryReader { g in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) { content }
                    .frame(maxWidth: .infinity, minHeight: g.size.height - 40, alignment: .leading).padding(20)
            }.scrollBounceBehavior(.basedOnSize)
        }
        .safeAreaInset(edge: .bottom) { VStack(spacing: 12) { actions }.padding(.horizontal, 20).padding(.vertical, 10) }
    }
}
