import Foundation

enum Applied {
    private static let key = "appliedIds"
    static var set: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: key) ?? []) }
        set { UserDefaults.standard.set(Array(newValue), forKey: key) }
    }
    static func has(_ id: String) -> Bool { set.contains(id) }
    static func add(_ id: String) { var s = set; s.insert(id); set = s }
    static func remove(_ id: String) { var s = set; s.remove(id); set = s }
    static func clear() { set = [] }
}

final class UI {
    static let shared = UI()
    var brand = "SUPER PROXY"
    var tagline = "PLAY • ENJOY • DOMINATE"
    var choose = "CHOOSE YOUR"
    var chooseSub = "Select your Free Fire version to continue"
    var footer = "BE THE LAST SURVIVOR"
    var safe = "SAFE"
    var risk = "RISK"
    var black = "BLACKLIST"
    var ready = "Ready"
    var applied = "Applied"
    var standby = "STANDBY"
    var locked = "Locked"

    func load(_ c: AppConfig) {
        if let v = c.tBrand, !v.isEmpty { brand = v }
        if let v = c.tTagline, !v.isEmpty { tagline = v }
        if let v = c.tChoose, !v.isEmpty { choose = v }
        if let v = c.tChooseSub, !v.isEmpty { chooseSub = v }
        if let v = c.tFooter, !v.isEmpty { footer = v }
        if let v = c.lSafe, !v.isEmpty { safe = v }
        if let v = c.lRisk, !v.isEmpty { risk = v }
        if let v = c.lBlack, !v.isEmpty { black = v }
        if let v = c.lReady, !v.isEmpty { ready = v }
        if let v = c.lApplied, !v.isEmpty { applied = v }
        if let v = c.lStandby, !v.isEmpty { standby = v }
        if let v = c.lLocked, !v.isEmpty { locked = v }
    }
}
