import SwiftUI

enum Stage { case splash, support, auth, game, panel }

struct RootView: View {
    @State private var stage: Stage = .splash
    @State private var selected = 0
    @State private var endDate = Date().addingTimeInterval(7 * 86400)
    @State private var showSettings = false
    @State private var groups: [[Feature]] = []
    @State private var err: String?
    @State private var pageList: [Page] = []
    @State private var loaded = false
    @State private var dir: CGFloat = 1
    @Environment(\.scenePhase) private var phase

    private var splashBinding: Binding<Bool> {
        Binding(get: { stage == .splash }, set: { if !$0 { stage = .panel } })
    }

    var body: some View {
        ZStack {
            AppBackground()
            VStack(spacing: 12) {
                if stage == .panel {
                    HeaderView(onBack: { withAnimation(.easeInOut(duration: 0.3)) { stage = .game } },
                               onSettings: { showSettings = true })
                }
                ZStack {
                    switch stage {
                    case .splash: SplashView().transition(.opacity)
                    case .support: SupportView { withAnimation(.easeInOut(duration: 0.3)) { stage = .auth } }
                    case .auth: AuthView { withAnimation(.easeInOut(duration: 0.3)) { stage = .game } }
                    case .game:
                        GameSelectView { g in
                            Sound.shared.game = g
                            withAnimation(.easeInOut(duration: 0.3)) { stage = .panel }
                        }
                    case .panel: panel
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                if stage == .panel && !pageList.isEmpty {
                    TabBar(pages: pageList, selected: $selected, splash: splashBinding, dir: $dir)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 5)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showSettings) { SettingsView() }
        .onReceive(NotificationCenter.default.publisher(for: .loggedOut)) { _ in
            loaded = false; pageList = []; groups = []; selected = 0
            Applied.clear()
            withAnimation(.easeInOut(duration: 0.3)) { stage = .auth }
        }
        .onChange(of: phase) { p in if p == .active, stage == .panel { Task { await load() } } }
        .onAppear {
            Task { await API.shared.clientLog("ENT", EntCheck.summary() + (Sec.jailbroken ? " JB" : " STOCK")) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                withAnimation(.easeInOut(duration: 0.45)) { stage = .support }
            }
        }
    }

    @ViewBuilder private var panel: some View {
        if pageList.isEmpty {
            VStack(spacing: 14) {
                ProgressView().progressViewStyle(CircularProgressViewStyle(tint: neon)).scaleEffect(1.15)
                Text(err ?? UI.shared.loading)
                    .font(.system(size: 11, weight: .bold, design: .rounded)).kern(1.6)
                    .foregroundColor(.white.opacity(0.7))
                if err != nil && UI.shared.vis("retry") {
                    Button { Task { await load() } } label: {
                        Text(UI.shared.retry).font(.system(size: 12, weight: .bold, design: .rounded)).kern(1.2)
                            .padding(.horizontal, 24).padding(.vertical, 11)
                            .liquidGlass(15, stroke: neon.opacity(0.4))
                    }.buttonStyle(PressStyle())
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear { if !loaded { loaded = true; Task { await load() } } }
        } else {
            PageView(page: pageList[min(selected, pageList.count - 1)],
                     items: groups[min(selected, groups.count - 1)],
                     endDate: endDate, onRefresh: { Task { await load() } })
                .id(selected)
                .transition(.asymmetric(insertion: .move(edge: dir > 0 ? .trailing : .leading).combined(with: .opacity),
                                        removal: .move(edge: dir > 0 ? .leading : .trailing).combined(with: .opacity)))
                .onAppear { if !loaded { loaded = true; Task { await load() } } }
        }
    }

    private func load() async {
        do {
            let cfg = try await API.shared.config()
            let p = buildPages(cfg)
            let names = cfg.tabs ?? [:]
            var g: [[Feature]] = p.map { _ in [] }
            for c in cfg.features ?? [] {
                let n = (names[c.tab] ?? c.tab).uppercased()
                if let i = p.firstIndex(where: { $0.tab == n }) { g[i].append(mapFeature(c)) }
            }
            await API.shared.clientLog("CFGOK", "\(p.count)")
            await MainActor.run {
                UI.shared.load(cfg); pageList = p; groups = g
                if selected >= p.count { selected = 0 }
                if let s = Session.expiry { endDate = s }
                err = nil
            }
        } catch {
            await API.shared.clientLog("CFGFAIL", "\(error)")
            await MainActor.run { err = API.short(error) }
        }
    }
}