import Foundation

enum Obf {
    private static let k: [UInt8] = [0x5A, 0x33, 0x91, 0x0C, 0xE7, 0x44]
    private static func d(_ b: String) -> String {
        guard let raw = Data(base64Encoded: b) else { return "" }
        var o = [UInt8]()
        o.reserveCapacity(raw.count)
        for (i, v) in raw.enumerated() { o.append(v ^ k[i % k.count]) }
        return String(decoding: o, as: UTF8.self)
    }
    static let build = 2
    static let brand = d("CWbBSbVkCmHeVL4=")
    static let ver = d("DHbDRaENH3exWtZqag==")
    static let base = d("MkflfJR+dRzweZUl") + d("dFTyeoYxNke/f48rKg==")
    static let kUser = d("L0D0fqwhIw==")
    static let kHwid = d("MkT4aA==")
    static let kSound = d("KVzkYoMLNA==")
    static let kGame = d("PVL8aQ==")
    static let hJSON = d("O0PhYI4nO0f4Y4lrMED+Yg==")
    static let hCT = d("GVz/eIIqLh7FdZch")
    static let hAuth = d("G0blZIg2M0nweI4rNA==")
    static let hBearer = d("GFbwfoI2eg==")
    static let hHwid = d("Ah7ZW64A")
    static let hIos = d("Ah7YQ7Q=")
    static let hDev = d("Ah7VaZEtOVY=")
    static let pConfig = d("dVLhZcgnNV33ZYA=")
    static let pAuth = d("dVLhZcglL0f5")
    static let pReset = d("dVLhZcg2P0D0eMovP0o=")
    static let pLogout = d("dVLhZcgoNVT+eZM=")
    static let pDown = d("dVLhZcggNUT/YIglPmz8Y4M=")
    static let pLog = d("dVLhZcgnNlr0YpMbNlz2")
    static let pTicket = d("dVLhZcgwM1D6aZM=")
    static let pArt = d("dVLhZcglKEfmY5Uv")
}