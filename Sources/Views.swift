import SwiftUI

struct HeaderView: View {
    var onBack: () -> Void
    var onSettings: () -> Void
    var body: some View {
        HStack(spacing: 8) {
            Button(action: onBack) {
                Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold)).foregroundColor(.white)
                    .frame(width: 43, height: 42).liquidGlass(14)
            }.buttonStyle(PressStyle())
            Spacer(minLength: 4)
            VStack(spacing: 5) {
                Text(UI.shared.brand).foregroundColor(iceBlue).font(.system(size: 23, weight: .black)).italic().kern(-0.5)
                    .onLongPressGesture { onSettings() }
                Label(Obf.ver, systemImage: "checkmark.shield.fill").font(.system(size: 10, weight: .bold)).kern(0.5)
                    .padding(.horizontal, 12).padding(.vertical, 5).liquidGlass(14)
            }
            Spacer(minLength: 4)
            Image(systemName: "bolt.fill").font(.system(size: 25, weight: .bold)).foregroundColor(iceBlue)
                .frame(width: 43, height: 42).shadow(color: neon.opacity(0.2), radius: 8)
        }
        .padding(.top, 3)
    }
}

struct PageView: View {
    let page: Page
    let items: [Feature]
    let endDate: Date
    let onRefresh: () -> Void
    @State private var spin = 0.0
    @State private var now = Date()

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 9) {
                Image(systemName: page.titleIcon).foregroundColor(iceBlue).font(.system(size: 21, weight: .semibold))
                Text(page.title).font(.system(size: 19, weight: .heavy)).kern(0.3)
                Spacer()
                Button { withAnimation(.easeInOut(duration: 0.7)) { spin += 360 }; onRefresh() } label: {
                    Image(systemName: "arrow.clockwise").foregroundColor(iceBlue).rotationEffect(.degrees(spin))
                        .frame(width: 38, height: 38).liquidGlass(19)
                }.buttonStyle(PressStyle())
            }
            ClockRow(endDate: endDate)
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 11) { ForEach(Array(items.enumerated()), id: \.element.id) { p in CardView(feature: p.element).smoothReveal(id: p.element.id, index: p.offset) } }
                    .padding(.vertical, 3).padding(.horizontal, 1)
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
    @State private var busy = false
    @State private var pending = false
    private static var tx: [String: Bool] = [:]
    private static var applied: [String: Bool] = [:]

    private var blocked: Bool { feature.status == "black" }
    private var statusText: String {
        switch feature.status { case "black": return UI.shared.black; case "risk": return UI.shared.risk; default: return UI.shared.safe }
    }
    private var statusColor: Color {
        switch feature.status { case "black": return .red; case "risk": return .orange; default: return Color.green }
    }
    private var accent: Color { feature.status == "black" ? .red : (feature.status == "risk" ? .orange : neon) }

    var body: some View {
        Button { tap() } label: {
            HStack(spacing: 12) {
                iconView
                VStack(alignment: .leading, spacing: 5) {
                    Text(feature.title).font(.system(size: 14, weight: .heavy)).foregroundColor(.white).lineLimit(1)
                    HStack(spacing: 6) {
                        Text(blocked ? UI.shared.locked : (on ? UI.shared.applied : UI.shared.ready)).font(.system(size: 11, weight: .medium)).foregroundColor(.white.opacity(0.8))
                        Badge(text: statusText, color: statusColor)
                    }
                    Text(err ?? (on ? UI.shared.applied.uppercased() : UI.shared.standby))
                        .font(.system(size: 9, weight: .heavy)).kern(0.45)
                        .foregroundColor(err == nil ? (on ? iceBlue : .white.opacity(0.55)) : .red)
                }
                Spacer(minLength: 4)
                HStack(spacing: 0) {
                    Capsule().fill(on ? LinearGradient(colors: [iceBlue, neon], startPoint: .topLeading, endPoint: .bottomTrailing) : LinearGradient(colors: [Color.white.opacity(0.13), Color.white.opacity(0.08)], startPoint: .top, endPoint: .bottom))
                        .frame(width: 43, height: 25)
                        .overlay(Circle().fill(Color.white).frame(width: 19, height: 19).offset(x: on ? 9 : -9))
                        .overlay(Capsule().stroke(Color.white.opacity(0.38), lineWidth: 0.8))
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 11)
            .frame(minHeight: 76)
            .liquidGlass(20, stroke: blocked ? Color.red.opacity(0.5) : accent.opacity(0.58), shadow: false).drawingGroup()
        }
        .buttonStyle(PressStyle())
        .onAppear {
            let has = CardView.tx[feature.id] ?? Patch.hasTx(feature)
            CardView.tx[feature.id] = has
            let ap = CardView.applied[feature.id] ?? Applied.has(feature.id)
            CardView.applied[feature.id] = ap
            on = ap && has
        }
        .opacity(blocked ? 0.55 : 1)
        .disabled(blocked)
    }

    private func tap() {
        guard !blocked else { return }
        if busy { pending = true; return }
        busy = true
        Task { await API.shared.clientLog("TAP", "\(feature.id) on=\(on)") }
        let next = !on
        CardView.tx[feature.id] = next
        withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) { on = next }
        err = nil
        Sound.shared.toggle(on: next)
        if next { Applied.add(feature.id) } else { Applied.remove(feature.id) }
        if next {
            Task {
                do { try await Patch.apply(feature) }
                catch {
                    on = false; Applied.remove(feature.id)
                    err = String(((error as? LocalizedError)?.errorDescription ?? "\(error)").prefix(230))
                    await API.shared.clientLog("PATCH", "\(error)")
                }
                done()
            }
        } else {
            do { try Patch.restore(feature) }
            catch {
                on = true; Applied.add(feature.id)
                err = String(((error as? LocalizedError)?.errorDescription ?? "\(error)").prefix(230))
                Task { await API.shared.clientLog("RSTERR", "\(error)") }
            }
            done()
        }
    }

    private func done() { busy = false; if pending { pending = false; tap() } }

    @ViewBuilder private var iconView: some View {
        if let h = feature.icon { RemoteIcon(url: API.shared.iconURL(h)) }
        else {
            Image(systemName: "square.stack.3d.up.fill").font(.system(size: 24, weight: .semibold)).foregroundColor(iceBlue)
                .frame(width: 53, height: 53).liquidGlass(15, stroke: neon.opacity(0.42))
        }
    }
}

struct SplashView: View {
    @State private var shown = false
    var body: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: "bolt.fill").font(.system(size: 76, weight: .bold)).foregroundColor(iceBlue).modifier(Pulse(color: neon))
            (Text("SUPER ").foregroundColor(.white) + Text("PROXY").foregroundColor(iceBlue))
                .font(.system(size: 35, weight: .black)).italic().kern(-0.8).modifier(Pulse(color: neon))
            Label(Obf.ver, systemImage: "checkmark.shield.fill").font(.system(size: 13, weight: .heavy)).foregroundColor(iceBlue)
                .padding(.horizontal, 14).padding(.vertical, 7).liquidGlass(18)
            Text(UI.shared.tagline).font(.system(size: 10, weight: .bold)).kern(4).foregroundColor(.white.opacity(0.7)).padding(.top, 5)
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
    @Namespace private var highlight
    var body: some View {
        HStack(spacing: 3) {
            ForEach(pages.indices, id: \.self) { i in
                Button {
                    dir = CGFloat(i >= selected ? 1 : -1)
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) { selected = i; splash = false }
                } label: {
                    tab(i)
                }.buttonStyle(PressStyle())
            }
        }
        .padding(6).liquidGlass(23, stroke: neon.opacity(0.65))
    }

    private func tab(_ i: Int) -> some View {
        VStack(spacing: 5) {
            Image(systemName: pages[i].tabIcon).font(.system(size: 18, weight: .semibold)).frame(height: 22)
            Text(pages[i].tab).font(.system(size: 8, weight: .heavy)).kern(0.2)
        }
        .foregroundColor(selected == i ? .white : .white.opacity(0.68))
        .frame(maxWidth: .infinity, minHeight: 51)
        .background(tabBG(i))
    }

    @ViewBuilder private func tabBG(_ i: Int) -> some View {
        if selected == i {
            RoundedRectangle(cornerRadius: 15)
                .fill(LinearGradient(colors: [neon.opacity(0.58), Color.blue.opacity(0.28)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(RoundedRectangle(cornerRadius: 15).stroke(iceBlue.opacity(0.65), lineWidth: 0.8))
                .matchedGeometryEffect(id: "tab", in: highlight)
        }
    }
}

struct ClockRow: View {
    let endDate: Date
    @State private var now = Date()

    var body: some View {
            HStack(spacing: 9) {
                Image(systemName: "clock.fill").foregroundColor(iceBlue).font(.system(size: 15))
                Text("TIME LEFT").font(.system(size: 11, weight: .heavy)).kern(0.8)
                Spacer()
                Text(timeText(now)).font(.system(size: 14, weight: .bold, design: .monospaced).monospacedDigit())
            }
            .padding(.horizontal, 14).padding(.vertical, 12).liquidGlass(17)
            .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { now = $0 }
    }

    private func timeText(_ now: Date) -> String {
        let s = max(0, Int(endDate.timeIntervalSince(now)))
        return String(format: "%dd  %02d:%02d:%02d", s / 86400, s % 86400 / 3600, s % 3600 / 60, s % 60)
    }
}
