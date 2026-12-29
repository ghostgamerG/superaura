import Foundation

extension API {
    func onUnauthorized() async {
        await MainActor.run {
            API.shared.token = ""; Session.expiry = nil
            NotificationCenter.default.post(name: .loggedOut, object: nil)
        }
    }
}
extension APIError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .http(let c, let m): return "http \(c) \(m)"
        case .network: return "network"
        case .hashMismatch: return "hash mismatch"
        }
    }
}