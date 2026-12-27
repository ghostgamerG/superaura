import Foundation
import Darwin
import MachO

enum Sec {
    static var jailbroken: Bool {
        let paths = ["/usr/lib/libfrida-gadget.dylib", "/var/jb/usr/lib/libfrida-gadget.dylib",
                     "/Library/MobileSubstrate/MobileSubstrate.dylib", "/Applications/Cydia.app",
                     "/var/jb/Applications/Sileo.app"]
        if paths.contains(where: { FileManager.default.fileExists(atPath: $0) }) { return true }
        for i in 0..<_dyld_image_count() {
            if let p = _dyld_get_image_name(i) {
                let s = String(cString: p)
                if s.contains("frida") || s.contains("Substrate") || s.contains("ellekit") { return true }
            }
        }
        return false
    }
}