import SwiftUI

enum Stage { case splash, support, auth, panel }

struct RootView: View {
    @State private var stage: Stage = .splash
    @State private var selected = 0
    @State private var endDate = Date().addingTimeInterval(7 * 86400)
    @State private var showSettings = false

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
                        SupportView { withAnimation(.easeInOut(duration: 0.3)) { stage = Session.valid ? .panel : .auth } }
                    case .auth:
                        AuthView { withAnimation(.easeInOut(duration: 0.3)) { stage = .panel } }
                    case .panel:
                        PageView(page: pages[selected], items: samples[selected], endDate: endDate)
                            .id(selected)
                            .transition(.opacity)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                if stage == .panel { TabBar(selected: $selected, splash: splashBinding) }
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
        .sheet(isPresented: $showSettings) { SettingsView() }
        .onReceive(NotificationCenter.default.publisher(for: .loggedOut)) { _ in stage = .auth }
        .onReceive(Timer.publish(every: 15, on: .main, in: .common).autoconnect()) { _ in
            if stage == .panel && !Session.valid { stage = .auth }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if let e = Session.expiry { endDate = e }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                withAnimation(.easeInOut(duration: 0.4)) { stage = .support }
            }
        }
    }
}
