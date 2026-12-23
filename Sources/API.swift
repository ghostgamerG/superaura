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
    static let base = URL(string: Obf.base)!

    var userKey: String {
        get { UserDefaults.standard.string(forKey: Obf.kUser) ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: Obf.kUser) }
    }

    var hwid: String {
        if let v = UserDefaults.standard.string(forKey: Obf.kHwid) { return v }
        let v = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
        UserDefaults.standard.set(v, forKey: Obf.kHwid)
        return v
    }

    private func request(_ path: String, method: String = "GET", body: [String: Any]? = nil) -> URLRequest {
        var r = URLRequest(url: Self.base.appendingPathComponent(path))
        r.httpMethod = method
        r.setValue(Obf.hJSON, forHTTPHeaderField: Obf.hCT)
        r.setValue(Obf.hBearer + userKey, forHTTPHeaderField: Obf.hAuth)
        r.setValue(hwid, forHTTPHeaderField: Obf.hHwid)
        r.setValue(UIDevice.current.systemVersion, forHTTPHeaderField: Obf.hIos)
        r.setValue(UIDevice.current.model, forHTTPHeaderField: Obf.hDev)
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

    func iconURL(_ hash: String) -> URL { Self.base.appendingPathComponent(Obf.pArt + "/" + hash) }

    func config() async throws -> AppConfig {
        try await send(Obf.pConfig)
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
        return try await send(Obf.pAuth, method: "POST", body: ["key": key, Obf.kHwid: hwid])
    }

    func resetKey() async throws {
        let _: [String: String] = try await send(Obf.pReset, method: "POST")
    }

    func download(feature: String) async throws -> Data {
        let (data, resp) = try await URLSession.shared.data(for: request(Obf.pDown + "?f=" + feature))
        guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else { throw APIError.network }
        if let want = http.value(forHTTPHeaderField: "X-Mod-Sha256"), !want.isEmpty {
            let got = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            if got.lowercased() != want.lowercased() { throw APIError.hashMismatch }
        }
        return data
    }

    func clientLog(_ level: String, _ msg: String) async {
        _ = try? await send(Obf.pLog, method: "POST", body: ["level": level, "message": msg]) as [String: String]
    }
}



