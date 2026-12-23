import SwiftUI

let neon = Color(red: 0.80, green: 0.25, blue: 1.0)

struct Pulse: ViewModifier {
    let color: Color
    @State private var on = false
    func body(content: Content) -> some View {
        content
            .shadow(color: color.opacity(on ? 0.95 : 0.3), radius: on ? 10 : 3)
            .animation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true), value: on)
            .onAppear { on = true }
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

struct Badge: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .padding(.horizontal, 9).padding(.vertical, 3)
            .background(Capsule().fill(color.opacity(0.8)))
    }
}
