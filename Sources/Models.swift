import Foundation

struct Feature: Identifiable {
    let id: String
    let title: String
    let icon: String?
    let status: String
}

struct Page {
    let tab: String
    let tabIcon: String
    let title: String
    let titleIcon: String
}

let pages: [Page] = [
    Page(tab: "AIM", tabIcon: "scope", title: "AIMS", titleIcon: "scope"),
    Page(tab: "CHAMS", tabIcon: "eye.fill", title: "CHAMS", titleIcon: "eye.fill"),
    Page(tab: "TEXTURE", tabIcon: "paintbrush.fill", title: "TEXTURE", titleIcon: "paintbrush.fill"),
    Page(tab: "MISC", tabIcon: "gearshape.2.fill", title: "MISC", titleIcon: "gearshape.2.fill"),
    Page(tab: "C++", tabIcon: "chevron.left.forwardslash.chevron.right", title: "C++", titleIcon: "chevron.left.forwardslash.chevron.right")
]

let relA = "Documents/contentcache/Compulsory/ios/gameassetbundles/avatar/assetindexer.U6Zffc4YIR3DslNj3cXvYGAqz58~3D"

func feat(_ t: String, _ s: String = "safe", _ file: String? = nil) -> Feature {
    Feature(id: t, title: t, icon: nil, status: s, fileId: file, rel: relA)
}

let samples: [[Feature]] = [
    [feat("AIM NECK X ANTENA"), feat("AIM BOT C+"), feat("AIM DRAG C+"), feat("AIM SIDE X", "risk"), feat("AIM VORTEX"), feat("MAGIC C+"), feat("AIM X LOCK")],
    [feat("Character Chams"), feat("Weapon Chams RGB"), feat("Weapon Champs White"), feat("Weapon Chams Spider"), feat("Character Chams Glow", "risk")],
    [feat("SKIN PACK A"), feat("SKIN PACK B"), feat("GUN SKIN GOLD", "black"), feat("GUN SKIN NEON")],
    [feat("FORCE 120 FPS"), feat("ANTENA BOOST"), feat("NO RECOIL"), feat("FAST SWITCH")],
    [feat("C++ CORE"), feat("MEMORY PATCH", "risk"), feat("ENGINE TWEAK")]
]

