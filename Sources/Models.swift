import Foundation

struct Feature: Identifiable {
    let id: String
    let title: String
    let icon: String?
    let status: String
    let fileId: String?
    let rel: String?
    let addOnly: Bool?
}

struct Page {
    let tab: String
    let tabIcon: String
    let title: String
    let titleIcon: String
}

let relA = "Documents/contentcache/Compulsory/ios/gameassetbundles/avatar/assetindexer.U6Zffc4YIR3DslNj3cXvYGAqz58~3D"

var pages: [Page] = []

func tabIcon(_ t: String) -> String {
    switch t.lowercased() {
    case "aim", "aims": return "scope"
    case "chams": return "eye.fill"
    case "texture", "skins", "skin": return "paintbrush.fill"
    case "misc": return "gearshape.2.fill"
    case "c++", "cpp": return "chevron.left.forwardslash.chevron.right"
    case "button", "buttons": return "bolt.fill"
    default: return "square.stack.3d.up.fill"
    }
}

func buildPages(_ cfg: AppConfig) -> [Page] {
    let items = cfg.controls ?? []
    var order: [String] = []
    for c in items where !order.contains(c.tab) { order.append(c.tab) }
    let names = cfg.tabLabels ?? [:]
    return order.map { t in
        let n = (names[t] ?? t).uppercased()
        return Page(tab: n, tabIcon: tabIcon(t), title: n, titleIcon: tabIcon(t))
    }
}

func statusOf(_ c: Ctrl) -> String {
    let t = (c.statusText ?? "").lowercased()
    if t.contains("black") || t.contains("block") || t.contains("lock") { return "black" }
    if t.contains("risk") || t.contains("warn") { return "risk" }
    return "safe"
}

func mapCtrl(_ c: Ctrl, max: Bool) -> Feature {
    let f = max ? (c.files?.max ?? c.files?.standard) : c.files?.standard
    let t = max ? (c.targets?.max ?? c.targets?.standard) : c.targets?.standard
    return Feature(id: c.id, title: c.title, icon: c.iconImageHash,
                   status: statusOf(c), fileId: f,
                   rel: t?.relativePath ?? relA,
                   addOnly: t?.addOnly ?? c.addOnly)
}
