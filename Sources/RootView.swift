import SwiftUI

enum Stage { case splash, support, auth, game, panel }

struct RootView: View {
    @State private var stage: Stage = .splash
    @State private var selected = 0
    @State private var endDate = Date().addingTimeInterval(7 * 86400)
    @State private var showSettings = false
    @State private var groups: [[Feature]] = []
    @State private var err: String?
    @State private var loaded = false

    private var splashBinding: Binding<Bool> {
        Binding(get: { stage == .splash }, set: { if !$0 { stage = .panel } })
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            LinearGradient(colors: [.red.opacity(0.45), .clear, .purple.opacity(0.35)],
                           startPoint: .topTrailing, endPoint: .bottomLeading)
                .ignoresSafeArea()

            VStack(spacing: 10) {
                if stage == .panel { HeaderView { showSettings = true } }
                ZStack {
                    switch stage {
                    case .splash:
                        SplashView().transition(.opacity)
                    case .support:
                        SupportView { withAnimation(.easeInOut(duration: 0.3)) { stage = Session.valid ? .game : .auth } }
                    case .auth:
                        AuthView { withAnimation(.easeInOut(duration: 0.3)) { stage = .game } }
                    case .game:
                        GameSelectView { g in
                            Sound.shared.game = g
                            withAnimation(.easeInOut(duration: 0.3)) { stage = .panel }
                        }
                    case .panel:
                        panel
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                if stage == .panel && !pages.isEmpty {
                    TabBar(selected: $selected, splash: splashBinding)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 4)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 44)
                .stroke(Color.red, lineWidth: 3)
                .modifier(Pulse(color: .red))
                .ignoresSafeArea()
                .allowsHitTesting(false)
        )
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showSettings) { SettingsView() }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                withAnimation(.easeInOut(duration: 0.4)) { stage = .support }
            }
        }
    }

    @ViewBuilder private var panel: some View {
        if pages.isEmpty {
            VStack(spacing: 12) {
                if err == nil { ProgressView().tint(neon) }
                Text(err ?? "LOADING CONTROLS").font(.system(size: 13, weight: .bold)).foregroundColor(.gray)
                if err != nil {
                    Button { Task { await load() } } label: {
                        Text("RETRY").font(.system(size: 14, weight: .heavy))
                            .padding(.horizontal, 22).padding(.vertical, 10)
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(neon, lineWidth: 1.5))
                    }
                    .buttonStyle(PressStyle())
                }
            }
            .onAppear { if !loaded { loaded = true; Task { await load() } } }
        } else {
            PageView(page: pages[min(selected, pages.count - 1)],
                     items: groups[min(selected, groups.count - 1)],
                     endDate: endDate)
                .id(selected)
                .transition(.opacity)
                .onAppear { if !loaded { loaded = true; Task { await load() } } }
        }
    }

    private func load() async {
        do {
            let cfg = try await API.shared.config()
            let p = buildPages(cfg)
            let names = cfg.tabs ?? [:]
            let isMax = Sound.shared.game == "max"
            var g: [[Feature]] = p.map { _ in [] }
            for c in cfg.features ?? [] {
                let n = (names[c.tab] ?? c.tab).uppercased()
                if let i = p.firstIndex(where: { $0.tab == n }) { g[i].append(mapFeature(c)) }
            }
            await API.shared.clientLog("CFGOK", "\(p.count)")
            await MainActor.run {
                pages = p
                groups = g
                if selected >= p.count { selected = 0 }
                if let s = Session.expiry { endDate = s }
                err = nil
            }
        } catch {
            await API.shared.clientLog("CFGFAIL", "\(error)")
            await MainActor.run { err = "ERR \(error)" }
        }
    }
}



