import Foundation
import CryptoKit
import UIKit

struct FeatureItem: Identifiable, Decodable {
    let id: String
    let title: String
    let tab: String
    let status: String?
    let statusText: String?
    let statusColor: String?
    let blocked: Bool?
    let fileId: String?
    let sha256: String?
    let iconHash: String?
    let target: String?
    let addOnly: Bool?
    let extraFile: String?
    let extraTarget: String?
}

struct AppConfig: Decodable {
    let brand: String?
    let homeTitle: String?
    let homeSubtitle: String?
    let accentHex: String?
    let website: String?
    let telegram: String?
    let discord: String?
    let maintenance: Bool?
    let announcement: String?
    let supported: Bool?
    let reason: String?
    let freeTrial: Bool?
    let tabs: [String: String]?
    let features: [FeatureItem]?
}

enum APIError: Error {
    case http(Int, String)
    case network
    case hashMismatch
}

final class API {
    static let shared = API()
    static let base = URL(string: "https://api.superaura.app")!

    var userKey: String {
        get { UserDefaults.standard.string(forKey: "userKey") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "userKey") }
    }

    var hwid: String {
        if let v = UserDefaults.standard.string(forKey: "hwid") { return v }
        let v = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
        UserDefaults.standard.set(v, forKey: "hwid")
        return v
    }

    private func request(_ path: String, method: String = "GET", body: [String: Any]? = nil) -> URLRequest {
        var r = URLRequest(url: Self.base.appendingPathComponent(path))
        r.httpMethod = method
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.setValue("Bearer " + userKey, forHTTPHeaderField: "Authorization")
        r.setValue(hwid, forHTTPHeaderField: "X-HWID")
        r.setValue(UIDevice.current.systemVersion, forHTTPHeaderField: "X-IOS")
        r.setValue(UIDevice.current.model, forHTTPHeaderField: "X-Device")
        if let b = body { r.httpBody = try? JSONSerialization.data(withJSONObject: b) }
        return r
    }

    private func send<T: Decodable>(_ path: String, method: String = "GET", body: [String: Any]? = nil) async throws -> T {
        do {
            let (data, resp) = try await URLSession.shared.data(for: request(path, method: method, body: body))
            guard let http = resp as? HTTPURLResponse else { throw APIError.network }
            if http.statusCode != 200 {
                let msg = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])??["message"] as? String ?? ""
                throw APIError.http(http.statusCode, msg)
            }
            return try JSONDecoder().decode(T.self, from: data)
        } catch let e as APIError {
            throw e
        } catch {
            throw APIError.network
        }
    }

    func config() async throws -> AppConfig {
        try await send("/api/config")
    }

    struct AuthReply: Decodable {
        let valid: Bool?
        let message: String?
        let expiresTs: Double?
        let planLabel: String?
        let features: [String]?
    }

    func auth(key: String) async throws -> AuthReply {
        userKey = key
        return try await send("/api/auth", method: "POST", body: ["key": key, "hwid": hwid])
    }

    func resetKey() async throws {
        let _: [String: String] = try await send("/api/reset-key", method: "POST")
    }

    func download(feature: String) async throws -> Data {
        let (data, resp) = try await URLSession.shared.data(for: request("/api/download_mod?f=" + feature))
        guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else { throw APIError.network }
        if let want = http.value(forHTTPHeaderField: "X-Mod-Sha256"), !want.isEmpty {
            let got = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            if got.lowercased() != want.lowercased() { throw APIError.hashMismatch }
        }
        return data
    }

    func clientLog(_ level: String, _ msg: String) async {
        _ = try? await send("/api/client_log", method: "POST", body: ["level": level, "message": msg]) as [String: String]
    }
}

