import SwiftUI

extension Notification.Name {
    static let loggedOut = Notification.Name("loggedOut")
}

struct SettingsView: View {
    @Environment(\.presentationMode) private var pm
    @State private var sound = Sound.shared.enabled
    @State private var game = Sound.shared.game
    @State private var busy = false

    private var keyMask: String {
        guard let k = Session.key, k.count > 6 else { return "-" }
        return String(k.prefix(4)) + "••••" + String(k.suffix(4))
    }

    private var timeLeft: String {
        guard let e = Session.expiry else { return "-" }
        let s = max(0, Int(e.timeIntervalSinceNow))
        return "\(s / 86400)d \(s % 86400 / 3600)h"
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 16) {
                HStack {
                    Text("SETTINGS").font(.system(size: 20, weight: .heavy))
                    Spacer()
                    Button { pm.wrappedValue.dismiss() } label: {
                        Image(systemName: "xmark").foregroundColor(.white)
                            .padding(9).overlay(Circle().stroke(neon.opacity(0.6)))
                    }
                }

                VStack(spacing: 0) {
                    row {
                        HStack {
                            Image(systemName: "speaker.wave.2.fill").foregroundColor(neon)
                            Text("Sound").font(.system(size: 15, weight: .semibold))
                            Spacer()
                            Toggle("", isOn: $sound).labelsHidden().toggleStyle(SwitchToggleStyle(tint: neon))
                                .onChange(of: sound) { v in Sound.shared.enabled = v }
                        }
                    }
                    Divider().background(neon.opacity(0.3))
                    row {
                        HStack {
                            Image(systemName: "gamecontroller.fill").foregroundColor(neon)
                            Text("Game").font(.system(size: 15, weight: .semibold))
                            Spacer()
                            Picker("", selection: $game) {
                                Text("FREE FIRE").tag("th")
                                Text("FF MAX").tag("max")
                            }
                            .pickerStyle(.segmented).frame(width: 190)
                            .onChange(of: game) { v in Sound.shared.game = v }
                        }
                    }
                }
                .background(RoundedRectangle(cornerRadius: 18).fill(Color.black.opacity(0.7)))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(neon.opacity(0.4)))

                VStack(spacing: 0) {
                    row {
                        HStack {
                            Image(systemName: "key.fill").foregroundColor(neon)
                            Text(keyMask).font(.system(size: 14, weight: .bold, design: .monospaced))
                            Spacer()
                            Text(timeLeft).font(.system(size: 13, weight: .bold)).foregroundColor(.green)
                        }
                    }
                    Divider().background(neon.opacity(0.3))
                    Button {
                        guard !busy else { return }
                        busy = true
                        Task {
                            try? await API.shared.resetKey()
                            busy = false
                        }
                    } label: {
                        HStack {
                            Image(systemName: "arrow.triangle.2.circlepath").foregroundColor(neon)
                            Text(busy ? "RESETTING" : "RESET DEVICE").font(.system(size: 14, weight: .bold))
                            Spacer()
                        }
                        .padding(14)
                    }
                    Divider().background(neon.opacity(0.3))
                    Button {
                        Session.clear()
                        NotificationCenter.default.post(name: .loggedOut, object: nil)
                        pm.wrappedValue.dismiss()
                    } label: {
                        HStack {
                            Image(systemName: "rectangle.portrait.and.arrow.right").foregroundColor(.red)
                            Text("LOG OUT").font(.system(size: 14, weight: .bold)).foregroundColor(.red)
                            Spacer()
                        }
                        .padding(14)
                    }
                }
                .background(RoundedRectangle(cornerRadius: 18).fill(Color.black.opacity(0.7)))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(neon.opacity(0.4)))

                Spacer()
                Text("SUPER PROXY  v1.0").font(.system(size: 12)).foregroundColor(.gray)
            }
            .padding(18)
        }
        .preferredColorScheme(.dark)
    }

    func row<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        content().padding(14)
    }
}

