import Foundation
import Security
import CryptoKit
import UIKit

struct FeatureItem: Identifiable, Decodable {
    let id: String
    let title: String
    let tab: String
    let status: String?
    let blocked: Bool?
    let fileId: String?
    let sha256: String?
    let iconHash: String?
    let rel: String?
    let addOnly: Bool?
}

struct AppConfig: Decodable {
    let brand: String?
    let message: String?
    let maintenance: Bool?
    let supported: Bool?
    let tBrand: String?
    let tTagline: String?
    let tChoose: String?
    let tChooseSub: String?
    let tFooter: String?
    let lSafe: String?
    let lRisk: String?
    let lBlack: String?
    let lReady: String?
    let lApplied: String?
    let lStandby: String?
    let lLocked: String?
    let tabs: [String: String]?
    let features: [FeatureItem]?
}

struct Ack: Decodable {}

enum APIError: Error {
    case http(Int, String)
    case network
    case hashMismatch
}

final class API {
    static let shared = API()

    var userKey: String {
        get { Keychain.get("uk") ?? "" }
        set { if newValue.isEmpty { Keychain.del("uk") } else { Keychain.set(newValue, "uk") } }
    }

    let net = URLSession(configuration: .default, delegate: Pinner(), delegateQueue: nil)

    var token: String {
        get {
            Keychain.get("tok") ?? ""
        }
        set {
            if newValue.isEmpty { Keychain.del("tok") } else { Keychain.set(newValue, "tok") }
        }
    }

    var hwid: String {
        if let v = Keychain.get("hwid"), !v.isEmpty { return v }
        if let u = UserDefaults.standard.string(forKey: Obf.kHwid), !u.isEmpty {
            Keychain.set(u, "hwid"); return u
        }
        let v = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
        Keychain.set(v, "hwid")
        return v
    }

    func url(_ path: String) -> URL {
        URL(string: Obf.base + path) ?? URL(string: Obf.base)!
    }

    func iconURL(_ hash: String) -> URL { url(Obf.pArt + "/" + hash) }

    private func request(_ path: String, method: String = "GET", body: [String: Any]? = nil) -> URLRequest {
        var r = URLRequest(url: url(path))
        r.httpMethod = method
        r.setValue(Obf.hJSON, forHTTPHeaderField: Obf.hCT)
        r.setValue(Obf.hBearer + token, forHTTPHeaderField: Obf.hAuth)
        r.setValue(hwid, forHTTPHeaderField: Obf.hHwid)
        r.setValue(UIDevice.current.systemVersion, forHTTPHeaderField: Obf.hIos)
        r.setValue(UIDevice.current.model, forHTTPHeaderField: Obf.hDev)
        if let b = body { r.httpBody = try? JSONSerialization.data(withJSONObject: b) }
        return r
    }

    private func send<T: Decodable>(_ path: String, method: String = "GET", body: [String: Any]? = nil) async throws -> T {
        do {
            let (data, resp) = try await net.spData(for: request(path, method: method, body: body))
            guard let http = resp as? HTTPURLResponse else { throw APIError.network }
            if http.statusCode == 401 { await onUnauthorized() }
            if http.statusCode != 200 {
                let msg = ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any])?["message"] as? String ?? ""
                throw APIError.http(http.statusCode, msg)
            }
            return try JSONDecoder().decode(T.self, from: data)
        } catch let e as APIError {
            throw e
        } catch {
            throw APIError.network
        }
    }

    func config() async throws -> AppConfig { try await send(Obf.pConfig) }

    func auth(key: String) async throws -> [String: Any] {
        guard key.range(of: "^[A-Za-z0-9][A-Za-z0-9-]{7,39}$", options: .regularExpression) != nil else { throw APIError.http(401, "Invalid key") }
        token = ""
        var req = request(Obf.pAuth, method: "POST", body: ["key": key, Obf.kHwid: hwid, "b": Obf.build])
        req.setValue(Obf.hBearer + key, forHTTPHeaderField: Obf.hAuth)
        let (data, resp) = try await net.spData(for: req)
        guard let http = resp as? HTTPURLResponse else { throw APIError.network }
        let obj = ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any]) ?? [:]
        if http.statusCode != 200 { throw APIError.http(http.statusCode, (obj["message"] as? String) ?? (obj["error"] as? String) ?? "") }
        guard obj["valid"] as? Bool == true, let t = obj["token"] as? String, t.count == 64,
              let ms = obj["expires_ts"] as? Double, ms > Date().timeIntervalSince1970 * 1000 else { throw APIError.http(401, "Invalid session") }
        token = t
        guard token == t else { throw APIError.http(401, "Keychain unavailable") }
        return obj
    }

    func resetKey() async throws {
        let _: Ack = try await send(Obf.pReset, method: "POST")
    }

    func download(feature fileId: String, progress: Meter) async throws -> (URL, String) {
        guard fileId.range(of: "^[a-zA-Z0-9_-]+$", options: .regularExpression) != nil else { throw APIError.network }
        struct Tk: Decodable { let t: String; let e: Int; let n: String }
        let tk: Tk = try await send(Obf.pTicket + "?f=" + fileId)
        let req = request(Obf.pDown + "?f=" + fileId + "&t=" + tk.t + "&e=" + String(tk.e) + "&n=" + tk.n)
        let (tmp, resp) = try await net.download(for: req, delegate: progress)
        guard let h = resp as? HTTPURLResponse, h.statusCode == 200,
              let hash = h.value(forHTTPHeaderField: "X-Mod-Sha256"), hash.count == 64 else {
            try? FileManager.default.removeItem(at: tmp)
            throw APIError.hashMismatch
        }
        return (tmp, hash.lowercased())
    }
}

final class Pinner: NSObject, URLSessionDelegate {
    static let pins: Set<String> = ["7f1b6128b2891b1bc44134b1986c01532707c1089a097d3535a989031621919f"]
    private static var reported = false

    func urlSession(_ s: URLSession, didReceive challenge: URLAuthenticationChallenge,
                    completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let trust = challenge.protectionSpace.serverTrust else {
            completionHandler(.performDefaultHandling, nil); return
        }
        if !SecTrustEvaluateWithError(trust, nil) {
            Pinner.reported = true
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }
        var ok = false
        if SecTrustGetCertificateCount(trust) > 0, let cert = SecTrustGetCertificateAtIndex(trust, 0),
           let key = SecCertificateCopyKey(cert),
           let raw = SecKeyCopyExternalRepresentation(key, nil) as Data? {
            let h = SHA256.hash(data: raw).map { String(format: "%02x", $0) }.joined()
            ok = Pinner.pins.contains(h)
        }
        if !ok {
            if !Pinner.reported {
                Pinner.reported = true
            }
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }
        completionHandler(.useCredential, URLCredential(trust: trust))
    }
}