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
    private var texts: [String: String] = [:]
    private var hidden: Set<String> = []

    func t(_ k: String, _ d: String) -> String {
        if let v = texts[k], !v.isEmpty { return v }
        return d
    }
    func vis(_ k: String) -> Bool { !hidden.contains(k) }

    var brand: String { t("brand", "SUPER PROXY") }
    var tagline: String { t("tagline", "PLAY • ENJOY • DOMINATE") }
    var choose: String { t("choose", "CHOOSE YOUR") }
    var chooseSub: String { t("choose_sub", "Select your Free Fire version to continue") }
    var footer: String { t("footer", "BE THE LAST SURVIVOR") }
    var safe: String { t("safe", "SAFE") }
    var risk: String { t("risk", "RISK") }
    var black: String { t("black", "BLACKLIST") }
    var ready: String { t("ready", "Ready") }
    var applied: String { t("applied", "Applied") }
    var standby: String { t("standby", "STANDBY") }
    var locked: String { t("locked", "Locked") }
    var verify: String { t("verify", "VERIFY") }
    var cont: String { t("continue", "CONTINUE") }
    var retry: String { t("retry", "RETRY") }
    var save: String { t("save", "SAVE") }
    var logout: String { t("logout", "LOG OUT") }
    var resetDevice: String { t("reset_device", "RESET DEVICE") }
    var timeLeft: String { t("time_left", "TIME LEFT") }
    var loading: String { t("loading", "LOADING CONTROLS") }

    func load(_ c: AppConfig) {
        texts = c.ui ?? [:]
        hidden = Set(c.hidden ?? [])
    }
}