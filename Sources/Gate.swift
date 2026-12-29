import SwiftUI

struct AuthView: View {
    let onSuccess: () -> Void
    @State private var key = Session.key ?? ""
    @State private var progress = 0.0
    @State private var step = 0
    @State private var busy = false
    @State private var armed = false
    @State private var error: String?
    private let labels = ["GATEWAY", "DEVICE AUTHENTICATING", "LICENSE"]

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            ZStack {
                Circle().stroke(neon.opacity(0.16), lineWidth: 10)
                Circle().trim(from: 0, to: min(progress, 100) / 100)
                    .stroke(LinearGradient(colors: [iceBlue, neon], startPoint: .topLeading, endPoint: .bottomTrailing), style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90)).animation(.linear(duration: 0.1))
                Circle().stroke(neon.opacity(0.12), lineWidth: 1).padding(18)
                VStack(spacing: 3) {
                    Text("\(Int(min(progress, 100)))%").font(.system(size: 32, weight: .black, design: .rounded).monospacedDigit()).foregroundColor(.white).animation(nil)
                    Text("SECURE STARTUP").font(.system(size: 9, weight: .heavy)).kern(1.1).foregroundColor(iceBlue)
                }
            }
            .frame(width: 164, height: 164).shadow(color: neon.opacity(0.22), radius: 12)
            VStack(alignment: .leading, spacing: 12) {
                ForEach(labels.indices, id: \.self) { i in
                    HStack(spacing: 10) {
                        Image(systemName: state(i)).foregroundColor(color(i)).font(.system(size: 15, weight: .bold))
                        Text(labels[i]).font(.system(size: 11, weight: .bold)).kern(0.6).foregroundColor(step > i ? .white : .white.opacity(0.52))
                    }
                }
            }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading).liquidGlass(19)
            if armed && !busy {
                SecureField("ENTER YOUR KEY", text: $key)
                    .disableAutocorrection(true).autocapitalization(.allCharacters)
                    .font(.system(size: 15, weight: .semibold, design: .monospaced))
                    .padding(16).liquidGlass(17)
            }
            if let e = error { Text(e).font(.system(size: 12, weight: .semibold)).foregroundColor(.red).multilineTextAlignment(.center) }
            if armed {
                Button { guard !busy, key.count >= 8 else { return }; Task { await run() } } label: {
                    HStack { Spacer(); Text(busy ? "VERIFYING" : (error == nil ? "VERIFY" : "RETRY")); Image(systemName: "arrow.right"); Spacer() }
                        .font(.system(size: 14, weight: .heavy)).kern(0.7).padding(.vertical, 16)
                        .background(LinearGradient(colors: [iceBlue, Color(red: 0.05, green: 0.38, blue: 0.95), Color(red: 0.04, green: 0.24, blue: 0.72)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .clipShape(Capsule()).overlay(Capsule().stroke(Color.white.opacity(0.48), lineWidth: 1))
                        .shadow(color: neon.opacity(0.28), radius: 13, y: 5)
                }.buttonStyle(PressStyle()).disabled(busy || key.count < 8).opacity(key.count >= 8 ? 1 : 0.62)
            }
            Spacer()
        }
        .padding(.horizontal, 22).padding(.vertical, 10)
        .onAppear { Task { await preflight() } }
    }

    func preflight() async {
        guard !armed else { return }
        error = nil; progress = 0; step = 0
        for _ in 0..<30 { try? await Task.sleep(nanoseconds: 20_000_000); progress += 1 }
        step = 1; armed = true
    }
    func state(_ i: Int) -> String {
        if step > i { return "checkmark.circle.fill" }
        if step == i && busy { return "circle.dotted" }
        return "circle"
    }
    func color(_ i: Int) -> Color {
        if step > i { return .green }
        if step == i && busy { return iceBlue }
        return .white.opacity(0.4)
    }
    func run() async {
        error = nil; busy = true; step = 1
        do {
            let reply = try await API.shared.auth(key: key.trimmingCharacters(in: .whitespacesAndNewlines))
            for _ in 0..<40 { try? await Task.sleep(nanoseconds: 12_000_000); progress += 1.5 }
            step = 2
            let ms = (reply["expires_ts"] as? Double) ?? 0
            let exp = ms > 0 ? Date(timeIntervalSince1970: ms / 1000) : Date.distantPast
            Session.save(key: key, expiry: exp); progress = 100
            try? await Task.sleep(nanoseconds: 350_000_000)
            busy = false; Sound.shared.welcome(); onSuccess()
        } catch APIError.network { busy = false; progress = 30; self.error = "NO CONNECTION" }
        catch let e as APIError {
            busy = false; progress = 30; step = 1
            if case .http(let c, let m) = e { self.error = c == 426 ? "UPDATE REQUIRED - INSTALL THE NEW BUILD" : (m.isEmpty ? "COULD NOT VERIFY YOUR KEY" : m) }
            else { self.error = "COULD NOT VERIFY YOUR KEY" }
        } catch { busy = false; progress = 30; step = 1; self.error = "COULD NOT VERIFY YOUR KEY" }
    }
}
