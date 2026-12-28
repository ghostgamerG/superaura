import SwiftUI

let neon = Color(red: 0.12, green: 0.66, blue: 1.0)
let iceBlue = Color(red: 0.38, green: 0.84, blue: 1.0)
let deepNavy = Color(red: 0.012, green: 0.035, blue: 0.085)
let glassFill = Color(red: 0.035, green: 0.105, blue: 0.19).opacity(0.78)

struct AppBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.008, green: 0.025, blue: 0.065), deepNavy, Color(red: 0.015, green: 0.045, blue: 0.105)], startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [neon.opacity(0.22), .clear], center: .center, startRadius: 0, endRadius: 190).frame(width: 380, height: 380).offset(x: 150, y: -330)
            RadialGradient(colors: [Color.blue.opacity(0.24), .clear], center: .center, startRadius: 0, endRadius: 180).frame(width: 360, height: 360).offset(x: -160, y: 330)
            GeometryReader { geo in
                Path { p in
                    p.move(to: CGPoint(x: -30, y: geo.size.height * 0.25))
                    p.addCurve(to: CGPoint(x: geo.size.width + 30, y: geo.size.height * 0.12), control1: CGPoint(x: geo.size.width * 0.25, y: geo.size.height * 0.03), control2: CGPoint(x: geo.size.width * 0.68, y: geo.size.height * 0.42))
                    p.move(to: CGPoint(x: -30, y: geo.size.height * 0.82))
                    p.addCurve(to: CGPoint(x: geo.size.width + 30, y: geo.size.height * 0.7), control1: CGPoint(x: geo.size.width * 0.32, y: geo.size.height * 0.98), control2: CGPoint(x: geo.size.width * 0.7, y: geo.size.height * 0.56))
                }
                .stroke(LinearGradient(colors: [neon.opacity(0.02), neon.opacity(0.23), iceBlue.opacity(0.05)], startPoint: .leading, endPoint: .trailing), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
                .blur(radius: 1)
            }
        }
        .ignoresSafeArea()
    }
}

struct GlassPanel: ViewModifier {
    var radius: CGFloat = 22
    var stroke: Color = neon.opacity(0.48)
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: radius).fill(LinearGradient(colors: [Color.white.opacity(0.105), glassFill, Color.black.opacity(0.38)], startPoint: .topLeading, endPoint: .bottomTrailing)))
            .clipShape(RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(LinearGradient(colors: [Color.white.opacity(0.34), stroke, Color.white.opacity(0.08)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.15))
    }
}

extension View {
    func liquidGlass(_ radius: CGFloat = 22, stroke: Color = neon.opacity(0.48)) -> some View {
        modifier(GlassPanel(radius: radius, stroke: stroke))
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
            .font(.system(size: 10, weight: .bold)).kern(0.35)
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background(Capsule().fill(color.opacity(0.2)))
            .overlay(Capsule().stroke(color.opacity(0.55), lineWidth: 0.8))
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