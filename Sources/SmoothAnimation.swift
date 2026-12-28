import SwiftUI

/// Tracks views that have already animated during the current app session.
@MainActor
final class RevealSession: ObservableObject {
    @Published private(set) var revealedItems: Set<String> = []

    func shouldAnimate(_ id: String) -> Bool {
        guard !revealedItems.contains(id) else { return false }
        revealedItems.insert(id)
        return true
    }

    func reset(_ id: String) {
        revealedItems.remove(id)
    }

    func resetAll() {
        revealedItems.removeAll()
    }
}

private struct SmoothRevealModifier: ViewModifier {
    let id: String
    let index: Int

    @EnvironmentObject private var revealSession: RevealSession
    @State private var isVisible = false

    private var delay: Double { min(Double(index) * 0.035, 0.28) }

    func body(content: Content) -> some View {
        content
            .opacity(isVisible ? 1 : 0)
            .offset(y: isVisible ? 0 : 22)
            .scaleEffect(isVisible ? 1 : 0.985)
            .onAppear {
                guard !isVisible else { return }

                if revealSession.shouldAnimate(id) {
                    withAnimation(.spring(response: 0.46, dampingFraction: 0.86).delay(delay)) {
                        isVisible = true
                    }
                } else {
                    isVisible = true
                }
            }
    }
}

extension View {
    /// Use a unique, stable ID for each function card or row.
    func smoothReveal(id: String, index: Int = 0) -> some View {
        modifier(SmoothRevealModifier(id: id, index: index))
    }
}
