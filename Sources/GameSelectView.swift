import SwiftUI

struct GameSelectView: View {
    let onPick: (String) -> Void
    @State private var show = false

    var body: some View {
        ZStack {
            Color(red: 0.02, green: 0.004, blue: 0.06).ignoresSafeArea()
            RadialGradient(colors: [Color(red: 0.16, green: 0, blue: 0.36), .clear],
                           center: .top, startRadius: 10, endRadius: 420).ignoresSafeArea()
            VStack(spacing: 16) {
                Spacer(minLength: 6)
                Text("♛").font(.system(size: 84))
                    .foregroundColor(Color(red: 0.63, green: 0, blue: 1))
                    .shadow(color: Color(red: 0.56, green: 0, blue: 1).opacity(0.9), radius: 22)
                (Text("SUPER").foregroundColor(.white) + Text(" PROXY").foregroundColor(Color(red: 0.61, green: 0, blue: 1)))
                    .font(.system(size: 34, weight: .black)).italic()
                Text(UI.shared.tagline)
                    .font(.system(size: 10, weight: .bold)).tracking(5)
                    .foregroundColor(Color(red: 0.78, green: 0.72, blue: 0.91))

                VStack(spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "gamecontroller.fill").foregroundColor(neon)
                        Text(UI.shared.choose).font(.system(size: 22, weight: .black)).italic()
                        Text("GAME").font(.system(size: 22, weight: .black)).italic().foregroundColor(neon)
                    }
                    Text(UI.shared.chooseSub)
                        .font(.system(size: 12)).foregroundColor(.gray)
                }
                .padding(.top, 26)

                card("FREE F⚡RE", "NORMAL", "th", purple: true)
                card("FREE F⚡RE", "MAX", "max", purple: false)

                Spacer()
                HStack(spacing: 10) {
                    Rectangle().fill(neon).frame(width: 40, height: 2)
                    Text(UI.shared.footer)
                        .font(.system(size: 10, weight: .bold)).tracking(4)
                        .foregroundColor(Color(red: 0.74, green: 0.4, blue: 1))
                    Rectangle().fill(neon).frame(width: 40, height: 2)
                }
                .padding(.bottom, 10)
            }
            .padding(.horizontal, 22)
            .opacity(show ? 1 : 0)
        }
        .onAppear { withAnimation(.easeOut(duration: 0.35)) { show = true } }
    }

    private func card(_ name: String, _ type: String, _ key: String, purple: Bool) -> some View {
        Button { onPick(key) } label: {
            HStack(spacing: 10) {
                ZStack {
                    Circle().fill((purple ? Color(red: 0.4, green: 0, blue: 1) : Color(red: 0.64, green: 0.42, blue: 0)).opacity(0.55))
                        .frame(width: 78, height: 78).blur(radius: 8)
                    Image(purple ? "ffnormal" : "ffmax").resizable().scaledToFill().frame(width: 76, height: 90).clipShape(RoundedRectangle(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).stroke(neon.opacity(0.5), lineWidth: 1.5))
                }
                .frame(width: 86)
                VStack(spacing: 2) {
                    Text(name).font(.system(size: 19, weight: .black)).italic().foregroundColor(.white)
                    Text(type).font(.system(size: 18, weight: .black)).italic()
                        .foregroundColor(purple ? neon : Color(red: 1, green: 0.79, blue: 0.13))
                }
                .frame(maxWidth: .infinity)
                Image(systemName: "chevron.right").font(.system(size: 20, weight: .bold)).foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(purple ? Color(red: 0.55, green: 0, blue: 1) : Color(red: 1, green: 0.74, blue: 0.08)))
                    .padding(.trailing, 10)
            }
            .frame(height: 118)
            .background(LinearGradient(colors: purple
                ? [Color(red: 0.15, green: 0, blue: 0.32), Color(red: 0.03, green: 0, blue: 0.08)]
                : [Color(red: 0.24, green: 0.14, blue: 0), Color(red: 0.03, green: 0, blue: 0.08)],
                startPoint: .leading, endPoint: .trailing))
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24)
                .stroke(LinearGradient(colors: [.orange, .red, purple ? neon : Color(red: 1, green: 0.74, blue: 0.08)],
                                       startPoint: .leading, endPoint: .trailing), lineWidth: 2))
            .shadow(color: (purple ? neon : Color.orange).opacity(0.6), radius: 14)
        }
        .buttonStyle(PressStyle())
    }
}


