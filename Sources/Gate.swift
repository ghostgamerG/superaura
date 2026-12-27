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
                Circle().stroke(neon.opacity(0.2), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: min(progress, 100) / 100)
                    .stroke(error == nil ? neon : Color.red, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.1))
                VStack(spacing: 2) {
                    Text("\(Int(min(progress, 100)))%").font(.system(size: 30, weight: .black).monospacedDigit())
                    Text("SECURE STARTUP").font(.system(size: 9, weight: .bold)).foregroundColor(.gray)
                }
            }
            .frame(width: 150, height: 150)
            .modifier(Pulse(color: neon))

            VStack(alignment: .leading, spacing: 8) {
                ForEach(labels.indices, id: \.self) { i in
                    HStack(spacing: 8) {
                        Image(systemName: state(i))
                            .foregroundColor(color(i))
                            .font(.system(size: 13, weight: .bold))
                        Text(labels[i]).font(.system(size: 12, weight: .semibold))
                            .foregroundColor(step > i ? .white : .gray)
                    }
                }
            }

            if armed && !busy {
                TextField("ENTER YOUR KEY", text: $key)
                    .disableAutocorrection(true)
                    .autocapitalization(.allCharacters)
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 18).fill(Color.black.opacity(0.7)))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(neon.opacity(0.35), lineWidth: 1))
            }

            if let e = error {
                Text(e).font(.system(size: 12)).foregroundColor(.red)
            }

            if armed {
                Button {
                    guard !busy, key.count >= 8 else { return }
                    Task { await run() }
                } label: {
                    Text(busy ? "VERIFYING" : (error == nil ? "VERIFY" : "RETRY"))
                        .font(.system(size: 15, weight: .heavy))
                        .frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(RoundedRectangle(cornerRadius: 24)
                            .fill(key.count >= 8 ? Color.purple.opacity(0.7) : Color.purple.opacity(0.25)))
                        .overlay(RoundedRectangle(cornerRadius: 24)
                            .stroke(LinearGradient(colors: [.orange, .red, neon], startPoint: .leading, endPoint: .trailing),
                                    lineWidth: 2))
                }
                .buttonStyle(PressStyle())
                .disabled(busy || key.count < 8)
            }

            Spacer()
        }
        .padding(.horizontal, 24)
        .onAppear { Task { await preflight() } }
    }

    func preflight() async {
        guard !armed else { return }
        error = nil
        progress = 0
        step = 0
        for _ in 0..<30 {
            try? await Task.sleep(nanoseconds: 20_000_000)
            progress += 1
        }
        step = 1
        armed = true
    }

    func state(_ i: Int) -> String {
        if step > i { return "checkmark.circle.fill" }
        if step == i && busy { return "circle.dotted" }
        return "circle"
    }

    func color(_ i: Int) -> Color {
        if step > i { return .green }
        if step == i && busy { return neon }
        return .gray.opacity(0.6)
    }

    func run() async {
        error = nil
        busy = true
        step = 1

        do {
            let reply = try await API.shared.auth(key: key.trimmingCharacters(in: .whitespacesAndNewlines))
            for _ in 0..<40 {
                try? await Task.sleep(nanoseconds: 12_000_000)
                progress += 1.5
            }
            step = 2
            let ms = (reply["expires_ts"] as? Double) ?? 0
            let exp = ms > 0 ? Date(timeIntervalSince1970: ms / 1000) : Date().addingTimeInterval(7 * 86400)
            Session.save(key: key, expiry: exp)
            progress = 100
            try? await Task.sleep(nanoseconds: 350_000_000)
            busy = false
            onSuccess()
        } catch APIError.network {
            busy = false
            progress = 30
            self.error = "NO CONNECTION"
        } catch let e as APIError {
            busy = false
            progress = 30
            step = 1
            if case .http(let c, let m) = e { self.error = c == 426 ? "UPDATE REQUIRED - INSTALL THE NEW BUILD" : (m.isEmpty ? "COULD NOT VERIFY YOUR KEY" : m) } else { self.error = "COULD NOT VERIFY YOUR KEY" }
        } catch {
            busy = false
            progress = 30
            step = 1
            self.error = "COULD NOT VERIFY YOUR KEY"
        }
    }
}