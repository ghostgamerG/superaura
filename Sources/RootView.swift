import SwiftUI

struct RootView: View {
    @State private var selected = 0
    @State private var splash = true
    @State private var endDate = Date().addingTimeInterval(7 * 86400)

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            LinearGradient(colors: [.red.opacity(0.45), .clear, .purple.opacity(0.35)],
                           startPoint: .topTrailing, endPoint: .bottomLeading)
                .ignoresSafeArea()

            VStack(spacing: 10) {
                HeaderView()
                ZStack {
                    if splash {
                        SplashView().transition(.opacity)
                    } else {
                        PageView(page: pages[selected], items: samples[selected], endDate: endDate)
                            .id(selected)
                            .transition(.opacity)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                TabBar(selected: $selected, splash: $splash)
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
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                withAnimation(.easeInOut(duration: 0.4)) { splash = false }
            }
        }
    }
}

struct HeaderView: View {
    var body: some View {
        HStack {
            Image(systemName: "bolt.fill")
                .font(.system(size: 44))
                .foregroundColor(neon)
                .rotationEffect(.degrees(30))
                .modifier(Pulse(color: neon))
                .frame(width: 60)
            Spacer()
            VStack(spacing: 6) {
                (Text("SUPER ").foregroundColor(.white) + Text("AURA").foregroundColor(neon))
                    .font(.system(size: 26, weight: .black))
                    .italic()
                Label("VERIFIED V1.0", systemImage: "checkmark.shield.fill")
                    .font(.system(size: 13, weight: .bold))
                    .padding(.horizontal, 14).padding(.vertical, 6)
                    .background(Capsule().fill(Color.purple.opacity(0.35)))
                    .overlay(Capsule().stroke(neon, lineWidth: 1.5))
            }
            Spacer()
            Color.clear.frame(width: 60, height: 1)
        }
    }
}

struct PageView: View {
    let page: Page
    let items: [String]
    let endDate: Date
    @State private var spin = 0.0

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Image(systemName: page.titleIcon).foregroundColor(neon).font(.title2)
                Text(page.title).font(.system(size: 19, weight: .heavy))
                Spacer()
                Button {
                    withAnimation(.easeInOut(duration: 0.7)) { spin += 360 }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .foregroundColor(.white)
                        .rotationEffect(.degrees(spin))
                        .padding(9)
                        .overlay(Circle().stroke(neon.opacity(0.6)))
                }
                .buttonStyle(PressStyle())
            }

            TimelineView(.periodic(from: .now, by: 1)) { context in
                HStack {
                    Image(systemName: "clock").foregroundColor(neon).font(.title3)
                    Text("TIME LEFT").font(.system(size: 13, weight: .bold))
                    Spacer()
                    Text(timeText(context.date))
                        .font(.system(size: 15, weight: .bold))
                        .monospacedDigit()
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.7)))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(neon.opacity(0.4)))
            }

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 12) {
                    ForEach(items.indices, id: \.self) { i in
                        CardView(title: items[i], index: i)
                    }
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 4)
            }
        }
    }

    func timeText(_ now: Date) -> String {
        let s = max(0, Int(endDate.timeIntervalSince(now)))
        return String(format: "%dd  %02d:%02d:%02d", s / 86400, s % 86400 / 3600, s % 3600 / 60, s % 60)
    }
}

struct CardView: View {
    let title: String
    let index: Int
    @State private var shown = false
    @State private var on = false

    private var tint: Color { [Color.purple, .blue, .red, .purple][index % 4] }

    var body: some View {
        Button {
            on.toggle()
        } label: {
            HStack(spacing: 16) {
                Image(systemName: "square.stack.3d.up.fill")
                    .font(.system(size: 28))
                    .foregroundColor(neon)
                    .frame(width: 62, height: 68)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.purple.opacity(0.25)))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(neon.opacity(0.5)))
                VStack(alignment: .leading, spacing: 6) {
                    Text(title).font(.system(size: 16, weight: .heavy))
                    HStack {
                        Text(on ? "Applied" : "Ready").font(.system(size: 13))
                        Badge(text: "NEW", color: .red)
                    }
                    Badge(text: on ? "ACTIVE" : "STANDBY", color: on ? .green : .gray)
                }
                Spacer()
                Circle()
                    .fill(on ? Color.green : Color.white.opacity(0.2))
                    .frame(width: 16, height: 16)
            }
            .foregroundColor(.white)
            .padding(12)
            .background(
                LinearGradient(colors: [.black, .black, tint.opacity(0.8)],
                               startPoint: .leading, endPoint: .trailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24)
                .stroke(LinearGradient(colors: [.orange, .red, tint],
                                       startPoint: .leading, endPoint: .trailing), lineWidth: 2))
        }
        .buttonStyle(PressStyle())
        .offset(x: shown ? 0 : 80)
        .opacity(shown ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.75).delay(Double(index) * 0.06)) {
                shown = true
            }
        }
    }
}

struct SplashView: View {
    @State private var shown = false

    var body: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: "bolt.fill")
                .font(.system(size: 90))
                .foregroundColor(neon)
                .modifier(Pulse(color: neon))
            Text("SUPER AURA")
                .font(.system(size: 40, weight: .black))
                .italic()
                .modifier(Pulse(color: neon))
            Label("VERIFIED V1.0", systemImage: "checkmark.shield.fill")
                .font(.system(size: 16, weight: .heavy))
                .foregroundColor(.yellow)
            Text("Unlock Your Power")
                .font(.system(size: 13, weight: .semibold))
                .italic()
                .padding(8)
                .overlay(Capsule().stroke(neon.opacity(0.6)))
            Spacer()
        }
        .scaleEffect(shown ? 1 : 0.6)
        .opacity(shown ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.6)) { shown = true }
        }
    }
}

struct TabBar: View {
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
                        Image(systemName: pages[i].tabIcon)
                            .font(.system(size: 19))
                            .frame(height: 24)
                            .scaleEffect(selected == i ? 1.2 : 1)
                        Text(pages[i].tab).font(.system(size: 9, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(
                        ZStack {
                            if selected == i {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color.purple.opacity(0.55))
                                    .matchedGeometryEffect(id: "tab", in: highlight)
                            }
                        }
                    )
                }
                .buttonStyle(PressStyle())
            }
        }
        .padding(6)
        .background(RoundedRectangle(cornerRadius: 26).fill(Color.black.opacity(0.85)))
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color.red, lineWidth: 1.5))
    }
}
