import UIKit
import Darwin

enum DeviceInfo {
    static var model: String {
        var s = utsname()
        uname(&s)
        let id = withUnsafeBytes(of: &s.machine) { raw -> String in
            String(decoding: raw.prefix(while: { $0 != 0 }), as: UTF8.self)
        }
        return names[id] ?? id
    }

    static var ios: String { UIDevice.current.systemVersion }

    static var supported: Bool {
        let p = ios.split(separator: ".").map { Int($0) ?? 0 }
        let major = p.first ?? 0
        return major >= 14 && major <= 27
    }

    static let ranges: [(Int, Int, Int, Int)] = [(15, 0, 17, 9), (18, 0, 18, 9), (26, 0, 26, 9)]

    static func within(_ v: String, _ r: (Int, Int, Int, Int)) -> Bool {
        let p = v.split(separator: ".").map { Int($0) ?? 0 }
        let major = p.count > 0 ? p[0] : 0
        let minor = p.count > 1 ? p[1] : 0
        if major < r.0 || major > r.2 { return false }
        if major == r.0 && minor < r.1 { return false }
        if major == r.2 && minor > r.3 { return false }
        return true
    }

    private static let names: [String: String] = [
        "iPhone12,1": "iPhone 11", "iPhone12,3": "iPhone 11 Pro", "iPhone12,5": "iPhone 11 Pro Max",
        "iPhone13,1": "iPhone 12 mini", "iPhone13,2": "iPhone 12", "iPhone13,3": "iPhone 12 Pro",
        "iPhone13,4": "iPhone 12 Pro Max", "iPhone14,2": "iPhone 13 Pro", "iPhone14,3": "iPhone 13 Pro Max",
        "iPhone14,4": "iPhone 13 mini", "iPhone14,5": "iPhone 13", "iPhone14,6": "iPhone SE 3",
        "iPhone14,7": "iPhone 14", "iPhone14,8": "iPhone 14 Plus", "iPhone15,2": "iPhone 14 Pro",
        "iPhone15,3": "iPhone 14 Pro Max", "iPhone15,4": "iPhone 15", "iPhone15,5": "iPhone 15 Plus",
        "iPhone16,1": "iPhone 15 Pro", "iPhone16,2": "iPhone 15 Pro Max", "iPhone16,3": "iPhone 16",
        "iPhone16,4": "iPhone 16 Plus", "iPhone17,1": "iPhone 16 Pro", "iPhone17,2": "iPhone 16 Pro Max",
        "iPhone17,3": "iPhone 16e", "iPhone18,1": "iPhone 17 Pro", "iPhone18,2": "iPhone 17 Pro Max",
        "iPhone18,3": "iPhone 17"
    ]
}
