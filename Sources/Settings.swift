import SwiftUI

extension Notification.Name { static let loggedOut = Notification.Name("loggedOut") }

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
            AppBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    HStack {
                        Text("SETTINGS").font(.system(size: 18, weight: .bold, design: .rounded)).kern(1.8).foregroundColor(.white)
                        Spacer()
                        Button { pm.wrappedValue.dismiss() } label: {
                            Image(systemName: "xmark").font(.system(size: 12, weight: .bold)).foregroundColor(iceBlue)
                                .frame(width: 36, height: 36).liquidGlass(18, stroke: Color.white.opacity(0.12))
                        }.buttonStyle(PressStyle())
                    }
                    VStack(spacing: 0) {
                        row {
                            HStack {
                                Image(systemName: "speaker.wave.2.fill").foregroundColor(iceBlue)
                                Text("Sound").font(.system(size: 14, weight: .medium, design: .rounded))
                                Spacer()
                                Toggle("", isOn: $sound).labelsHidden().toggleStyle(SwitchToggleStyle(tint: neon))
                                    .onChange(of: sound) { v in Sound.shared.enabled = v }
                            }
                        }
                        Divider().background(Color.white.opacity(0.1))
                        row {
                            HStack {
                                Image(systemName: "gamecontroller.fill").foregroundColor(iceBlue)
                                Text("Game").font(.system(size: 14, weight: .medium, design: .rounded))
                                Spacer()
                                Picker("", selection: $game) {
                                    Text("FREE FIRE").tag("th")
                                    Text("FF MAX").tag("max")
                                }.pickerStyle(.segmented).frame(width: 170)
                                    .onChange(of: game) { v in Sound.shared.game = v }
                            }
                        }
                    }.liquidGlass(20)
                    VStack(spacing: 0) {
                        row {
                            HStack {
                                Image(systemName: "key.fill").foregroundColor(iceBlue)
                                Text(keyMask).font(.system(size: 13, weight: .bold, design: .monospaced))
                                Spacer()
                                Text(timeLeft).font(.system(size: 12, weight: .bold, design: .rounded)).foregroundColor(iceBlue)
                            }
                        }
                        if UI.shared.vis("reset_device") {
                            Divider().background(Color.white.opacity(0.1))
                            Button {
                                guard !busy else { return }; busy = true
                                Task { try? await API.shared.resetKey(); busy = false }
                            } label: {
                                HStack {
                                    Image(systemName: "arrow.triangle.2.circlepath").foregroundColor(iceBlue)
                                    Text(busy ? "RESETTING" : UI.shared.resetDevice)
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                    Spacer()
                                    if busy { ProgressView().progressViewStyle(CircularProgressViewStyle(tint: iceBlue)) }
                                }.padding(14).contentShape(Rectangle())
                            }.buttonStyle(PressStyle())
                        }
                        if UI.shared.vis("logout") {
                            Divider().background(Color.white.opacity(0.1))
                            Button {
                                Task {
                                    await API.shared.logout()
                                    Session.clear(); Applied.clear()
                                    NotificationCenter.default.post(name: .loggedOut, object: nil)
                                    pm.wrappedValue.dismiss()
                                }
                            } label: {
                                HStack {
                                    Image(systemName: "rectangle.portrait.and.arrow.right")
                                        .foregroundColor(Color(red: 1, green: 0.45, blue: 0.45))
                                    Text(UI.shared.logout).font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundColor(Color(red: 1, green: 0.45, blue: 0.45))
                                    Spacer()
                                }.padding(14).contentShape(Rectangle())
                            }.buttonStyle(PressStyle())
                        }
                    }.liquidGlass(20)
                    Spacer()
                    Text("SUPER PROXY  v1.0").font(.system(size: 10, weight: .medium, design: .rounded)).kern(1.4)
                        .foregroundColor(.white.opacity(0.4))
                }
                .padding(18)
            }
        }.preferredColorScheme(.dark)
    }
    func row<C: View>(@ViewBuilder _ content: () -> C) -> some View { content().padding(14) }
}