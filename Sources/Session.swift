import Foundation
import Security

enum Keychain {
    private static let service = "com.superproxy.session"

    static func set(_ value: String, _ account: String) {
        let base: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                   kSecAttrService as String: service,
                                   kSecAttrAccount as String: account]
        SecItemDelete(base as CFDictionary)
        var add = base
        add[kSecValueData as String] = Data(value.utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        SecItemAdd(add as CFDictionary, nil)
    }

    static func get(_ account: String) -> String? {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                kSecAttrService as String: service,
                                kSecAttrAccount as String: account,
                                kSecReturnData as String: true,
                                kSecMatchLimit as String: kSecMatchLimitOne]
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess,
              let d = out as? Data else { return nil }
        return String(decoding: d, as: UTF8.self)
    }

    static func del(_ account: String) {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                kSecAttrService as String: service,
                                kSecAttrAccount as String: account]
        SecItemDelete(q as CFDictionary)
    }
}

enum Session {
    static var key: String? {
        get { Keychain.get("key") }
        set { if let v = newValue { Keychain.set(v, "key") } else { Keychain.del("key") } }
    }

    static var expiry: Date? {
        get { Keychain.get("exp").flatMap { Double($0) }.map { Date(timeIntervalSince1970: $0) } }
        set { if let v = newValue { Keychain.set(String(v.timeIntervalSince1970), "exp") } else { Keychain.del("exp") } }
    }

    static var valid: Bool {
        guard key != nil, let e = expiry else { return false }
        return e.timeIntervalSinceNow > 60
    }

    static func save(key: String, expiry: Date) {
        self.key = key
        self.expiry = expiry
        API.shared.userKey = key
    }

    static func clear() {
        API.shared.token = ""
        key = nil
        expiry = nil
        API.shared.userKey = ""
    }
}
