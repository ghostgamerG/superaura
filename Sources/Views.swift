import SwiftUI

struct HeaderView: View {
    var onBack: () -> Void
    var onSettings: () -> Void
    var body: some View {
        HStack {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 22, weight: .bold)).foregroundColor(.white)
                    .frame(width: 60, height: 44)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.purple.opacity(0.3)))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(neon.opacity(0.6)))
            }
            .buttonStyle(PressStyle())
            Spacer()
            VStack(spacing: 6) {
                Text(UI.shared.brand).foregroundColor(neon)
                    .font(.system(size: 26, weight: .black)).italic()
                    .onLongPressGesture { onSettings() }
                Label(Obf.ver, systemImage: "checkmark.shield.fill")
                    .font(.system(size: 13, weight: .bold))
                    .padding(.horizontal, 14).padding(.vertical, 6)
                    .background(Capsule().fill(Color.purple.opacity(0.35)))
                    .overlay(Capsule().stroke(neon, lineWidth: 1.5))
            }
            Spacer()
            Image(systemName: "bolt.fill")
                .font(.system(size: 34)).foregroundColor(neon)
                .rotationEffect(.degrees(30)).modifier(Pulse(color: neon)).frame(width: 60)
        }
    }
}

struct PageView: View {
    let page: Page
    let items: [Feature]
    let endDate: Date
    @State private var spin = 0.0

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Image(systemName: page.titleIcon).foregroundColor(neon).font(.title2)
                Text(page.title).font(.system(size: 19, weight: .heavy))
                Spacer()
                Button { withAnimation(.easeInOut(duration: 0.7)) { spin += 360 } } label: {
                    Image(systemName: "arrow.clockwise").foregroundColor(.white)
                        .rotationEffect(.degrees(spin)).padding(9)
                        .overlay(Circle().stroke(neon.opacity(0.6)))
                }
                .buttonStyle(PressStyle())
            }

            TimelineView(.periodic(from: .now, by: 1)) { context in
                HStack {
                    Image(systemName: "clock").foregroundColor(neon).font(.title3)
                    Text("TIME LEFT").font(.system(size: 13, weight: .bold))
                    Spacer()
                    Text(timeText(context.date)).font(.system(size: 15, weight: .bold)).monospacedDigit()
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.7)))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(neon.opacity(0.4)))
            }

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 12) {
                    ForEach(items) { f in
                        CardView(feature: f)
                    }
                }
                .padding(.vertical, 6).padding(.horizontal, 4)
            }
        }
    }

    func timeText(_ now: Date) -> String {
        let s = max(0, Int(endDate.timeIntervalSince(now)))
        return String(format: "%dd  %02d:%02d:%02d", s / 86400, s % 86400 / 3600, s % 3600 / 60, s % 60)
    }
}

struct CardView: View {
    let feature: Feature
    @State private var on = false
    @State private var err: String?
    @State private var busy = false@@    @State private var pending = false

    private var blocked: Bool { feature.status == "black" }
    private var tint: Color {
        switch feature.status {
        case "black": return .red
        case "risk": return .orange
        default: return .purple
        }
    }
    private var statusText: String {
        switch feature.status {
        case "black": return UI.shared.black
        case "risk": return UI.shared.risk
        default: return UI.shared.safe
        }
    }
    private var statusColor: Color {
        switch feature.status {
        case "black": return .red
        case "risk": return .orange
        default: return .green
        }
    }

    var body: some View {
        Button {
            tap()
        } label: {
            HStack(spacing: 14) {
                iconView
                VStack(alignment: .leading, spacing: 6) {
                    Text(feature.title).font(.system(size: 16, weight: .heavy))
                    HStack(spacing: 6) {
                        Text(blocked ? UI.shared.locked : (on ? UI.shared.applied : UI.shared.ready)).font(.system(size: 13))
                        Badge(text: statusText, color: statusColor)
                    }
                    Badge(text: err ?? (on ? UI.shared.applied.uppercased() : UI.shared.standby), color: err != nil ? .red : (on ? .green : .gray))
                }
                Spacer()
                Circle().fill(on ? Color.green : Color.white.opacity(0.2)).frame(width: 16, height: 16)
            }
            .foregroundColor(.white).padding(12)
            .background(LinearGradient(colors: [.black, .black, tint.opacity(0.8)],
                                       startPoint: .leading, endPoint: .trailing))
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24)
                .stroke(LinearGradient(colors: [.orange, .red, tint],
                                       startPoint: .leading, endPoint: .trailing), lineWidth: 2))
        }
        .buttonStyle(PressStyle())
        .onAppear { on = Applied.has(feature.id) && Patch.hasTx(feature) }
        .opacity(blocked ? 0.55 : 1)
    }

    private func tap() {
        guard !blocked else { return }
        if busy { pending = true; return }
        busy = true
        Task { await API.shared.clientLog("TAP", "\(feature.id) on=\(on)") }
        let next = !on
        on = next
        err = nil
        Sound.shared.toggle(on: next)
        if next { Applied.add(feature.id) } else { Applied.remove(feature.id) }
        if next {
            Task {
                do { try await Patch.apply(feature) }
                catch { on = false; Applied.remove(feature.id); err = String(((error as? LocalizedError)?.errorDescription ?? "\(error)").prefix(230)); await API.shared.clientLog("PATCH", "\(error)") }
                done()
            }
        } else {
            do { try Patch.restore(feature) } catch { on = true; Applied.add(feature.id); err = String(((error as? LocalizedError)?.errorDescription ?? "\(error)").prefix(230)); Task { await API.shared.clientLog("RSTERR", "\(error)") } }
            done()
        }
    }

    private func done() {
        busy = false
        if pending { pending = false; tap() }
    }

    @ViewBuilder private var iconView: some View {
        if let h = feature.icon {
            AsyncImage(url: API.shared.iconURL(h)) { img in
                img.resizable().scaledToFill()
            } placeholder: {
                ProgressView().tint(neon)
            }
            .frame(width: 62, height: 68)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(neon.opacity(0.5)))
        } else {
            Image(systemName: "square.stack.3d.up.fill")
                .font(.system(size: 28)).foregroundColor(neon)
                .frame(width: 62, height: 68)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.purple.opacity(0.25)))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(neon.opacity(0.5)))
        }
    }
}

struct SplashView: View {
    @State private var shown = false

    var body: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: "bolt.fill").font(.system(size: 90)).foregroundColor(neon)
                .modifier(Pulse(color: neon))
            Text(UI.shared.brand).font(.system(size: 38, weight: .black)).italic()
                .modifier(Pulse(color: neon))
            Label(Obf.ver, systemImage: "checkmark.shield.fill")
                .font(.system(size: 16, weight: .heavy)).foregroundColor(.yellow)
            Text(UI.shared.tagline).font(.system(size: 13, weight: .semibold)).italic()
                .padding(8).overlay(Capsule().stroke(neon.opacity(0.6)))
            Spacer()
        }
        .scaleEffect(shown ? 1 : 0.6).opacity(shown ? 1 : 0)
        .onAppear { withAnimation(.spring(response: 0.8, dampingFraction: 0.6)) { shown = true } }
    }
}

struct TabBar: View {
    let pages: [Page]
    @Binding var selected: Int
    @Binding var splash: Bool
    @Namespace private var highlight

    var body: some View {
        HStack(spacing: 0) {
            ForEach(pages.indices, id: \.self) { i in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                        selected = i
                        splash = false
                    }
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: pages[i].tabIcon).font(.system(size: 19))
                            .frame(height: 24).scaleEffect(selected == i ? 1.2 : 1)
                        Text(pages[i].tab).font(.system(size: 9, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(ZStack {
                        if selected == i {
                            RoundedRectangle(cornerRadius: 16).fill(Color.purple.opacity(0.55))
                                .matchedGeometryEffect(id: "tab", in: highlight)
                        }
                    })
                }
                .buttonStyle(PressStyle())
            }
        }
        .padding(6)
        .background(RoundedRectangle(cornerRadius: 26).fill(Color.black.opacity(0.85)))
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color.red, lineWidth: 1.5))
    }
}






