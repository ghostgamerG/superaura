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

    static func digestFile(_ p: String) -> String? {
        guard let d = try? Data(contentsOf: URL(fileURLWithPath: p)) else { return nil }
        return digest(d)
    }

    static func hasTx(_ f: Feature) -> Bool {
        guard let rel = f.rel else { return false }
        return TxStore.find(bundle, rel) != nil
    }

    static func apply(_ f: Feature) async throws {
        guard let fileId = f.fileId, let rel = f.rel else { throw PatchError.container("no fileId/rel") }
        var err: NSString?
        guard let root = SPContainer.dataPath(forBundle: bundle, error: &err) else {
            await API.shared.clientLog("CTFAIL", (err as String?) ?? "nil")
            throw PatchError.container((err as String?) ?? "nil")
        }
        await API.shared.clientLog("CTOK", root + " :: " + rel)

        let dest = root + "/" + rel
        let data = try await API.shared.download(feature: fileId)
        let fm = FileManager.default
        try fm.createDirectory(atPath: (dest as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        try fm.createDirectory(atPath: backupDir(), withIntermediateDirectories: true)

        let existing = TxStore.find(bundle, rel)
        let bk = backupDir() + "/" + bundle + "__" + rel.replacingOccurrences(of: "/", with: "~")
        var origDigest = existing?.originalDigest ?? ""
        var origExisted = existing?.originalExisted ?? false

        if existing == nil {
            origExisted = fm.fileExists(atPath: dest)
            if origExisted {
                let orig = (try? Data(contentsOf: URL(fileURLWithPath: dest))) ?? Data()
                origDigest = digest(orig)
                try? fm.removeItem(atPath: bk)
                try orig.write(to: URL(fileURLWithPath: bk))
            }
        }

        do {
            try data.write(to: URL(fileURLWithPath: dest))
        } catch {
            throw PatchError.write("\((error as NSError).code) \(rel)")
        }

        let back = digestFile(dest) ?? ""
        if back != digest(data) { throw PatchError.write("verify \(rel)") }

        TxStore.put(PatchTx(bundle: bundle, root: root, rel: rel, backup: bk,
                            originalDigest: origDigest, replacementDigest: back,
                            originalExisted: origExisted, createdAt: Date().timeIntervalSince1970))
    }

    static func restore(_ f: Feature) throws {
        guard let rel = f.rel else { return }
        guard let tx = TxStore.find(bundle, rel) else {
            throw PatchError.container("no transaction \(rel)")
        }
        let fm = FileManager.default
        let dest = tx.root + "/" + rel
        let cur = digestFile(dest) ?? ""
        if !cur.isEmpty, cur != tx.replacementDigest {
            throw PatchError.container("target changed, re-apply \(rel)")
        }
        if tx.originalExisted {
            let want = (try? Data(contentsOf: URL(fileURLWithPath: tx.backup))) ?? Data()
            try? fm.removeItem(atPath: dest)
            do {
                try want.write(to: URL(fileURLWithPath: dest))
            } catch {
                throw PatchError.write("restore \((error as NSError).code) \(rel)")
            }
            if (digestFile(dest) ?? "") != tx.originalDigest {
                throw PatchError.write("restore verify \(rel)")
            }
        } else {
            try? fm.removeItem(atPath: dest)
        }
        try? fm.removeItem(atPath: tx.backup)
        TxStore.drop(bundle, rel)
    }
}