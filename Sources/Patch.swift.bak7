import Foundation
import CryptoKit

enum Patch {
    static var bundle: String {
        Sound.shared.game == "max" ? "com.dts.freefiremax" : "com.dts.freefireth"
    }

    static func backupDir() -> String {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("backup", isDirectory: true).path
    }

    static func digest(_ d: Data) -> String {
        SHA256.hash(data: d).map { String(format: "%02x", $0) }.joined()
    }

    static func apply(_ f: Feature) async throws {
        guard let fileId = f.fileId, let rel = f.rel else { throw PatchError.container("no fileId/rel") }
        if SPContainer.isRunning(bundle) {
            throw PatchError.container("close FREE FIRE fully, then try again")
        }
        var err: NSString?
        guard let root = SPContainer.dataPath(forBundle: bundle, error: &err) else {
            await API.shared.clientLog("CTFAIL", (err as String?) ?? "nil")
            throw PatchError.container((err as String?) ?? "nil")
        }
        await API.shared.clientLog("CTOK", root)

        let dest = root + "/" + rel
        let data = try await API.shared.download(feature: fileId)
        let fm = FileManager.default
        try fm.createDirectory(atPath: (dest as NSString).deletingLastPathComponent,
                               withIntermediateDirectories: true)

        let b = backupDir() + "/" + rel.replacingOccurrences(of: "/", with: "~")
        try? fm.createDirectory(atPath: backupDir(), withIntermediateDirectories: true)
        if fm.fileExists(atPath: dest), !fm.fileExists(atPath: b) {
            try? fm.copyItem(atPath: dest, toPath: b)
        }

        do {
            try data.write(to: URL(fileURLWithPath: dest))
        } catch {
            throw PatchError.write("\((error as NSError).code) \(rel)")
        }

        let back = (try? Data(contentsOf: URL(fileURLWithPath: dest))) ?? Data()
        if digest(back) != digest(data) {
            throw PatchError.write("verify \(back.count)/\(data.count) \(rel)")
        }
    }

    static func restore(_ f: Feature) throws {
        guard let rel = f.rel else { return }
        if SPContainer.isRunning(bundle) {
            throw PatchError.container("close FREE FIRE fully, then try again")
        }
        var err: NSString?
        guard let root = SPContainer.dataPath(forBundle: bundle, error: &err) else {
            throw PatchError.container((err as String?) ?? "nil")
        }
        let b = backupDir() + "/" + rel.replacingOccurrences(of: "/", with: "~")
        let dest = root + "/" + rel
        let fm = FileManager.default
        guard fm.fileExists(atPath: b) else {
            throw PatchError.container("no backup \(rel)")
        }
        let want = (try? Data(contentsOf: URL(fileURLWithPath: b))) ?? Data()
        try? fm.removeItem(atPath: dest)
        do {
            try fm.copyItem(atPath: b, toPath: dest)
        } catch {
            throw PatchError.write("restore \((error as NSError).code) \(rel)")
        }
        let back = (try? Data(contentsOf: URL(fileURLWithPath: dest))) ?? Data()
        if digest(back) != digest(want) {
            throw PatchError.write("restore verify \(rel)")
        }
        try? fm.removeItem(atPath: b)
    }
}