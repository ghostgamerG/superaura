import Foundation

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

let samples: [[String]] = [
    ["AIM NECK X ANTENA", "AIM BOT C+", "AIM DRAG C+", "AIM SIDE X", "AIM VORTEX", "MAGIC C+", "AIM X LOCK"],
    ["Character Chams", "Weapon Chams RGB", "Weapon Champs White", "Weapon Chams Spider", "Character Chams Glow"],
    ["SKIN PACK A", "SKIN PACK B", "GUN SKIN GOLD", "GUN SKIN NEON"],
    ["FORCE 120 FPS", "ANTENA BOOST", "NO RECOIL", "FAST SWITCH"],
    ["C++ CORE", "MEMORY PATCH", "ENGINE TWEAK"]
]
