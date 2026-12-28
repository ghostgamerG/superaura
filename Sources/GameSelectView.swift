import SwiftUI

struct GameSelectView: View {
    let onPick: (String) -> Void
    @State private var show = false

    var body: some View {
        ZStack {
            ScrollView(showsIndicators: false) {
            VStack(spacing: 15) {
                Spacer(minLength: 8)
                ZStack {
                    Circle().fill(neon.opacity(0.13)).frame(width: 105, height: 105).blur(radius: 22)
                    Image(systemName: "crown.fill").font(.system(size: 58)).foregroundColor(iceBlue).modifier(Pulse(color: neon))
                }
                (Text("SUPER ").foregroundColor(.white) + Text("PROXY").foregroundColor(iceBlue))
                    .font(.system(size: 32, weight: .black)).italic().kern(-0.8)
                Text(UI.shared.tagline).font(.system(size: 10, weight: .bold)).kern(4.5).foregroundColor(iceBlue.opacity(0.8))
                VStack(spacing: 7) {
                    HStack(spacing: 7) {
                        Image(systemName: "gamecontroller.fill").foregroundColor(neon)
                        Text(UI.shared.choose).font(.system(size: 21, weight: .black)).italic()
                        Text("GAME").font(.system(size: 21, weight: .black)).italic().foregroundColor(iceBlue)
                    }
                    Text(UI.shared.chooseSub).font(.system(size: 12, weight: .medium)).foregroundColor(.white.opacity(0.55))
                }
                .padding(.top, 25).padding(.bottom, 10)
                card("FREE F⚡RE", "NORMAL", "th", accent: neon)
                card("FREE F⚡RE", "MAX", "max", accent: Color(red: 1, green: 0.76, blue: 0.24))
                Spacer(minLength: 15)
                HStack(spacing: 10) {
                    Capsule().fill(neon.opacity(0.7)).frame(width: 34, height: 1)
                    Text(UI.shared.footer).font(.system(size: 9, weight: .bold)).kern(3.4).foregroundColor(iceBlue.opacity(0.78))
                    Capsule().fill(neon.opacity(0.7)).frame(width: 34, height: 1)
                }.padding(.bottom, 12)
            }
            }
            .padding(.horizontal, 18)
            .opacity(show ? 1 : 0)
            .offset(y: show ? 0 : 10)
        }
        .onAppear { withAnimation(.easeOut(duration: 0.5)) { show = true } }
    }

    private func card(_ name: String, _ type: String, _ key: String, accent: Color) -> some View {
        Button { onPick(key) } label: {
            HStack(spacing: 14) {
                Image(key == "max" ? "ffmax" : "ffnormal")
                    .resizable().scaledToFill()
                    .frame(width: 82, height: 82)
                    .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).stroke(Color.white.opacity(0.45), lineWidth: 1))
                    .shadow(color: accent.opacity(0.25), radius: 9)
                VStack(spacing: 5) {
                    Text(name).font(.system(size: 17, weight: .black)).italic().foregroundColor(.white)
                    Text(type).font(.system(size: 16, weight: .black)).italic().foregroundColor(accent)
                }.frame(maxWidth: .infinity)
                Image(systemName: "arrow.right").font(.system(size: 17, weight: .bold)).foregroundColor(.white)
                    .frame(width: 42, height: 42).background(Circle().fill(accent.opacity(0.24)))
                    .overlay(Circle().stroke(accent.opacity(0.8), lineWidth: 1))
            }
            .padding(12).frame(height: 108).liquidGlass(25, stroke: accent.opacity(0.75))
        }
        .buttonStyle(PressStyle())
    }
}
