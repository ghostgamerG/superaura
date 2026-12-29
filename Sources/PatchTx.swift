import Foundation

struct PatchTx: Codable {
    var bundle: String
    var root: String
    var rel: String
    var resolved: String
    var backup: String
    var originalDigest: String
    var replacementDigest: String
    var originalExisted: Bool
    var createdAt: Double
}

enum TxStore {
    static func url() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base.appendingPathComponent("tx.json")
    }
    static func load() -> [PatchTx] {
        guard let d = try? Data(contentsOf: url()) else { return [] }
        return (try? JSONDecoder().decode([PatchTx].self, from: d)) ?? []
    }
    static func save(_ t: [PatchTx]) {
        if let d = try? JSONEncoder().encode(t) { try? d.write(to: url()) }
    }
    static func find(_ bundle: String, _ rel: String) -> PatchTx? {
        load().first { $0.bundle == bundle && $0.rel == rel }
    }
    static func put(_ tx: PatchTx) {
        var all = load().filter { !($0.bundle == tx.bundle && $0.rel == tx.rel) }
        all.append(tx)
        save(all)
    }
    static func drop(_ bundle: String, _ rel: String) {
        save(load().filter { !($0.bundle == bundle && $0.rel == rel) })
    }
}