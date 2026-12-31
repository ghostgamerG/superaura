import SwiftUI

struct HeaderView: View {
    var onBack: () -> Void
    var onSettings: () -> Void
    var body: some View {
        HStack(spacing: 8) {
            Button(action: onBack) {
                Image(systemName: "chevron.left").font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                    .frame(width: 44, height: 44).liquidGlass(16, stroke: Color.white.opacity(0.14))
            }.buttonStyle(PressStyle())
            Spacer(minLength: 4)
            VStack(spacing: 4) {
                Text(UI.shared.brand).foregroundColor(neon)
                    .font(.system(size: 11, weight: .bold, design: .rounded)).kern(2.6)
                Label(Obf.ver, systemImage: "checkmark.shield.fill")
                    .font(.system(size: 9, weight: .semibold, design: .rounded)).kern(0.4)
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .liquidGlass(12, stroke: neon.opacity(0.32))
            }
            Spacer(minLength: 4)
            Button(action: onSettings) {
                Image(systemName: "shield.lefthalf.filled").font(.system(size: 19, weight: .medium)).foregroundColor(.white)
                    .frame(width: 44, height: 44).liquidGlass(16, stroke: Color.white.opacity(0.14))
            }.buttonStyle(PressStyle())
        }
        .padding(.top, 2)
    }
}

struct PageView: View {
    let page: Page
    let items: [Feature]
    let endDate: Date
    let onRefresh: () -> Void
    @State private var spin = 0.0

    var body: some View {
        VStack(spacing: 11) {
            HStack(spacing: 8) {
                Image(systemName: page.titleIcon).foregroundColor(iceBlue).font(.system(size: 15, weight: .semibold))
                Text(page.title).font(.system(size: 12, weight: .bold, design: .rounded)).kern(2.0)
                    .foregroundColor(.white.opacity(0.86))
                Spacer()
                Button { withAnimation(.easeInOut(duration: 0.7)) { spin += 360 }; onRefresh() } label: {
                    Image(systemName: "arrow.clockwise").foregroundColor(iceBlue).rotationEffect(.degrees(spin))
                        .frame(width: 36, height: 36).liquidGlass(18, stroke: Color.white.opacity(0.12))
                }.buttonStyle(PressStyle())
            }
            ClockRow(endDate: endDate)
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 10) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { p in
                        CardView(feature: p.element).smoothReveal(id: p.element.id, index: p.offset)
                    }
                }
                .padding(.vertical, 3).padding(.horizontal, 1)
            }
            .clipped()
        }
    }
}

struct CardView: View {
    let feature: Feature
    @State private var on = false
    @State private var err: String?
    @State private var busy = false
    @State private var pending = false

    private var blocked: Bool { feature.status == "black" }
    private var accent: Color { blocked ? Color(red: 1, green: 0.42, blue: 0.42) : (feature.status == "risk" ? .orange : neon) }
    private var pill: (String, Color) {
        switch feature.status {
        case "black": return (UI.shared.black, Color.red)
        case "risk": return (UI.shared.risk, .orange)
        default: return (UI.shared.safe, Color.green)
        }
    }
    private var stateText: String {
        if let e = err { return e }
        if blocked { return UI.shared.locked.uppercased() }
        if busy { return "WORKING" }
        return on ? UI.shared.applied.uppercased() : UI.shared.standby
    }

    var body: some View {
        Button { tap() } label: {
            HStack(spacing: 12) {
                iconView
                VStack(alignment: .leading, spacing: 6) {
                    Text(feature.title).font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.white).lineLimit(1)
                    HStack(spacing: 6) {
                        Badge(text: pill.0, color: pill.1)
                        Text(stateText)
                            .font(.system(size: 9, weight: .bold, design: .rounded)).kern(1.1)
                            .foregroundColor(err != nil ? Color(red: 1, green: 0.45, blue: 0.45) : (on ? iceBlue : .white.opacity(0.5)))
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 4)
                toggleDot
            }
            .padding(.horizontal, 13).padding(.vertical, 12)
            .frame(minHeight: 74)
            .liquidGlass(24, stroke: blocked ? Color.red.opacity(0.45) : accent.opacity(0.42), shadow: false)
        }
        .buttonStyle(PressStyle())
        .onAppear { if !busy { on = Applied.has(feature.id) && Patch.hasTx(feature) } }
        .opacity(blocked ? 0.55 : 1)
        .disabled(blocked)
    }

    private var toggleDot: some View {
        Capsule()
            .fill(on ? LinearGradient(colors: [iceBlue, neon], startPoint: .topLeading, endPoint: .bottomTrailing)
                     : LinearGradient(colors: [Color.white.opacity(0.13), Color.white.opacity(0.08)], startPoint: .top, endPoint: .bottom))
            .frame(width: 43, height: 25)
            .overlay(Circle().fill(Color.white).frame(width: 19, height: 19).offset(x: on ? 9 : -9))
            .overlay(Capsule().stroke(Color.white.opacity(0.34), lineWidth: 0.8))
    }

    private func tap() {
        guard !blocked else { return }
        if busy { pending = true; return }
        busy = true
        Task { await API.shared.clientLog("TAP", "\(feature.id) on=\(on)") }
        let next = !on
        withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) { on = next }
        err = nil
        Sound.shared.toggle(on: next)
        if next { Applied.add(feature.id) } else { Applied.remove(feature.id) }
        if next {
            Task {
                do {
                    try await Patch.apply(feature)
                    if Patch.hasTx(feature) { Applied.add(feature.id); on = true }
                    else { on = false; Applied.remove(feature.id); err = "NOT APPLIED" }
                }
                catch {
                    on = false; Applied.remove(feature.id)
                    err = API.short(error)
                    await API.shared.clientLog("PATCH", "\(error)")
                }
                done()
            }
        } else {
            do { try Patch.restore(feature) }
            catch {
                on = true; Applied.add(feature.id)
                err = API.short(error)
                Task { await API.shared.clientLog("RSTERR", "\(error)") }
            }
            done()
        }
    }

    private func done() { busy = false; if pending { pending = false; tap() } }

    @ViewBuilder private var iconView: some View {
        if let h = feature.icon { RemoteIcon(url: API.shared.iconURL(h)) }
        else {
            Image(systemName: "square.stack.3d.up.fill").font(.system(size: 21, weight: .semibold)).foregroundColor(iceBlue)
                .frame(width: 50, height: 50).liquidGlass(16, stroke: neon.opacity(0.38))
        }
    }
}

struct SplashView: View {
    @State private var shown = false
    var body: some View {
        VStack(spacing: 15) {
            Spacer()
            Image(systemName: "shield.lefthalf.filled").font(.system(size: 70, weight: .light))
                .foregroundColor(iceBlue).modifier(Pulse(color: neon))
            (Text("SUPER ").foregroundColor(.white) + Text("PROXY").foregroundColor(neon))
                .font(.system(size: 33, weight: .bold, design: .rounded)).kern(-0.6)
                .modifier(Pulse(color: neon))
            Label(Obf.ver, systemImage: "checkmark.shield.fill").font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(iceBlue).padding(.horizontal, 13).padding(.vertical, 6)
                .liquidGlass(18, stroke: neon.opacity(0.3))
            Text(UI.shared.tagline).font(.system(size: 9, weight: .bold, design: .rounded)).kern(3.6)
                .foregroundColor(.white.opacity(0.62)).padding(.top, 4)
            Spacer()
        }
        .scaleEffect(shown ? 1 : 0.94).opacity(shown ? 1 : 0)
        .onAppear { withAnimation(.easeOut(duration: 0.7)) { shown = true } }
    }
}

struct TabBar: View {
    let pages: [Page]
    @Binding var selected: Int
    @Binding var splash: Bool
    @Binding var dir: CGFloat
    var body: some View {
        HStack(spacing: 3) {
            ForEach(pages.indices, id: \.self) { i in
                Button {
                    dir = CGFloat(i >= selected ? 1 : -1)
                    withAnimation(.easeOut(duration: 0.18)) { selected = i; splash = false }
                } label: { tab(i) }.buttonStyle(PressStyle())
            }
        }
        .padding(6).liquidGlass(23, stroke: neon.opacity(0.4))
    }

    private func tab(_ i: Int) -> some View {
        VStack(spacing: 5) {
            Image(systemName: pages[i].tabIcon).font(.system(size: 17, weight: .semibold)).frame(height: 21)
            Text(pages[i].tab).font(.system(size: 8, weight: .bold, design: .rounded)).kern(0.2)
        }
        .foregroundColor(selected == i ? .white : .white.opacity(0.62))
        .frame(maxWidth: .infinity, minHeight: 50)
        .background(tabBG(i))
    }

    @ViewBuilder private func tabBG(_ i: Int) -> some View {
        if selected == i {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(LinearGradient(colors: [neon.opacity(0.5), Color.blue.opacity(0.24)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(iceBlue.opacity(0.55), lineWidth: 0.8))
        }
    }
}

struct ClockRow: View {
    let endDate: Date
    @State private var now = Date()

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: "clock.fill").foregroundColor(iceBlue).font(.system(size: 13))
            Text(UI.shared.timeLeft).font(.system(size: 10, weight: .bold, design: .rounded)).kern(1.4)
                .foregroundColor(.white.opacity(0.7))
            Spacer()
            Text(timeText(now)).font(.system(size: 14, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundColor(.white)
        }
        .padding(.horizontal, 14).padding(.vertical, 11).liquidGlass(17, stroke: Color.white.opacity(0.12))
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { now = $0 }
    }

    private func timeText(_ now: Date) -> String {
        let s = max(0, Int(endDate.timeIntervalSince(now)))
        return String(format: "%dd  %02d:%02d:%02d", s / 86400, s % 86400 / 3600, s % 3600 / 60, s % 60)
    }
}