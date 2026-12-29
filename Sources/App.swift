import SwiftUI

@main
struct SuperAuraApp: App {
    @StateObject private var revealSession = RevealSession()
    var body: some Scene { WindowGroup { RootView().environmentObject(revealSession) } }
}
