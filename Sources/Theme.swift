import SwiftUI

let neon = Color(red: 0.28, green: 0.69, blue: 1.0)
let iceBlue = Color(red: 0.55, green: 0.88, blue: 1.0)
let deepNavy = Color(red: 0.025, green: 0.075, blue: 0.16)
let midBlue = Color(red: 0.035, green: 0.19, blue: 0.34)
let glassFill = Color(red: 0.05, green: 0.16, blue: 0.29).opacity(0.72)

struct AppBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [deepNavy, midBlue, Color(red: 0.025, green: 0.08, blue: 0.18)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(neon.opacity(0.18)).frame(width: 260, height: 260)
                .blur(radius: 65).offset(x: 145, y: -300)
            Circle().fill(Color.cyan.opacity(0.13)).frame(width: 220, height: 220)
                .blur(radius: 70).offset(x: -150, y: 260)
            GeometryReader { geo in
                Path { p in
                    p.move(to: CGPoint(x: -30, y: geo.size.height * 0.26))
                    p.addCurve(to: CGPoint(x: geo.size.width + 30, y: geo.size.height * 0.13),
                               control1: CGPoint(x: geo.size.width * 0.26, y: geo.size.height * 0.03),
                               control2: CGPoint(x: geo.size.width * 0.68, y: geo.size.height * 0.42))
                    p.move(to: CGPoint(x: -30, y: geo.size.height * 0.83))
                    p.addCurve(to: CGPoint(x: geo.size.width + 30, y: geo.size.height * 0.71),
                               control1: CGPoint(x: geo.size.width * 0.32, y: geo.size.height * 0.98),
                               control2: CGPoint(x: geo.size.width * 0.7, y: geo.size.height * 0.56))
                }
                .stroke(LinearGradient(colors: [neon.opacity(0.03), neon.opacity(0.22), iceBlue.opacity(0.05)],
                                       startPoint: .leading, endPoint: .trailing),
                        style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
                .blur(radius: 1)
            }
        }
        .ignoresSafeArea()
    }
}

struct GlassPanel: ViewModifier {
    var radius: CGFloat = 24
    var stroke: Color = Color.white.opacity(0.16)
    var shadow: Bool = false
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(LinearGradient(colors: [Color.white.opacity(0.10), glassFill, Color.black.opacity(0.36)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing)))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(stroke, lineWidth: 1))
            .shadow(color: shadow ? Color.black.opacity(0.18) : Color.clear, radius: shadow ? 22 : 0, y: shadow ? 10 : 0)
    }
}

extension View {
    func liquidGlass(_ radius: CGFloat = 24, stroke: Color = Color.white.opacity(0.16), shadow: Bool = false) -> some View {
        modifier(GlassPanel(radius: radius, stroke: stroke, shadow: shadow))
    }
}

struct Pulse: ViewModifier {
    let color: Color
    @State private var on = false
    func body(content: Content) -> some View {
        content
            .shadow(color: color.opacity(on ? 0.65 : 0.2), radius: on ? 13 : 4)
            .onAppear { on = true }
            .animation(Animation.easeInOut(duration: 2.0).repeatForever(autoreverses: true))
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.78))
    }
}

struct Badge: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text)
            .font(.system(size: 9, weight: .bold, design: .rounded)).kern(0.8)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(Capsule().fill(color.opacity(0.18)))
            .overlay(Capsule().stroke(color.opacity(0.5), lineWidth: 0.8))
            .foregroundColor(color)
    }
}

struct Kern: ViewModifier {
    let v: CGFloat
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) { content.kerning(v) } else { content }
    }
}

extension View {
    func kern(_ v: CGFloat) -> some View { modifier(Kern(v: v)) }
}