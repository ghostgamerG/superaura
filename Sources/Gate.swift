import SwiftUI

struct AuthView: View {
    let onSuccess: () -> Void
    @State private var key = ""
    @State private var progress = 0.0
    @State private var step = 0
    @State private var busy = false
    @State private var error: String?

    private let labels = ["GATEWAY", "DEVICE AUTHENTICATING", "LICENSE"]

    var body: some View {
        VStack(spacing: 18) {
            Spacer()

            ZStack {
                Circle()
                    .stroke(neon.opacity(0.2), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: progress / 100)
                    .stroke(error == nil ? neon : Color.red, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.1), value: progress)
                VStack(spacing: 2) {
                    Text("\(Int(progress))%").font(.system(size: 30, weight: .black)).monospacedDigit()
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

            if !busy {
                TextField("ENTER YOUR KEY", text: $key)
                    .autocorrectionDisabled()
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.black.opacity(0.7)))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(neon.opacity(0.5)))
            }

            if let e = error {
                Text(e).font(.system(size: 12)).foregroundColor(.red)
            }

            Button {
                guard !busy, key.count >= 8 else { return }
                Task { await run() }
            } label: {
                Text(busy ? "VERIFYING" : (error == nil ? "VERIFY" : "RETRY"))
                    .font(.system(size: 15, weight: .heavy))
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 16)
                        .fill(key.count >= 8 ? Color.purple.opacity(0.7) : Color.purple.opacity(0.25)))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(neon, lineWidth: 1.5))
            }
            .buttonStyle(PressStyle())
            .disabled(busy || key.count < 8)

            Spacer()
        }
        .padding(.horizontal, 24)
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
        progress = 0
        step = 0

        for _ in 0..<30 {
            try? await Task.sleep(nanoseconds: 18_000_000)
            progress += 1
        }
        step = 1

        do {
            let reply = try await API.shared.auth(key: key.trimmingCharacters(in: .whitespacesAndNewlines))
            for _ in 0..<40 {
                try? await Task.sleep(nanoseconds: 14_000_000)
                progress += 1
            }
            step = 2
            let iso = (reply["expires_at"] as? String).flatMap { ISO8601DateFormatter().date(from: $0) }
            let num = (reply["expiresAt"] as? Double) ?? (reply["expires"] as? Double)
            let exp = iso ?? num.map { Date(timeIntervalSince1970: $0) } ?? Date().addingTimeInterval(7 * 86400)
            Session.save(key: key, expiry: exp)
            progress = 100
            try? await Task.sleep(nanoseconds: 350_000_000)
            busy = false
            onSuccess()
        } catch APIError.network {
            progress = 100
            Session.save(key: key, expiry: Date().addingTimeInterval(7 * 86400))
            busy = false
            onSuccess()
        } catch {
            busy = false
            progress = 0
            step = 0
            if let e = error as? APIError, case .http(_, let m) = e, !m.isEmpty { self.error = m } else { self.error = "COULD NOT VERIFY YOUR KEY" }
        }
    }
}

