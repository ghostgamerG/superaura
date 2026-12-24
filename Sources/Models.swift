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
    let items = cfg.features ?? []
    var order: [String] = []
    for f in items where !order.contains(f.tab) { order.append(f.tab) }
    let names = cfg.tabs ?? [:]
    return order.map { t in
        let n = (names[t] ?? t).uppercased()
        return Page(tab: n, tabIcon: tabIcon(t), title: n, titleIcon: tabIcon(t))
    }
}

func mapFeature(_ f: FeatureItem) -> Feature {
    let st = f.blocked == true ? "black" : (f.status ?? "safe")
    return Feature(id: f.id, title: f.title, icon: f.iconHash, status: st,
                   fileId: f.fileId, rel: f.rel ?? relA, addOnly: f.addOnly)
}

