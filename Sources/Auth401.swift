import Foundation

extension API {
    func onUnauthorized() async {
        await MainActor.run {
            Session.clear()
            NotificationCenter.default.post(name: .loggedOut, object: nil)
        }
    }
}