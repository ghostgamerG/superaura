import SwiftUI

struct SupportView: View {
    let onContinue: () -> Void
    @State private var supported: Bool? = nil

    private var appVer: String { (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "-" }
    private var appBuild: String { (Bundle.main.infoDictionary?["CFBundleVersion"] as? String) ?? "-" }

    var body: some View {
        VStack(spacing: 17) {
            Spacer()
            ZStack {
                Circle().fill(neon.opacity(0.13)).frame(width: 130, height: 130).blur(radius: 25)
                Image(systemName: supported == true ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                    .font(.system(size: 67, weight: .medium)).foregroundColor(supported == true ? Color.green : iceBlue)
                    .modifier(Pulse(color: supported == true ? .green : neon))
            }
            Text(supported == nil ? "CHECKING VERSION" : (supported == true ? "VERSION VERIFIED" : "UNSUPPORTED VERSION"))
                .font(.system(size: 19, weight: .heavy)).kern(0.7)
                .foregroundColor(supported == nil ? .white : (supported == true ? .green : .red))
            VStack(spacing: 0) {
                row("App", appVer + " (" + appBuild + ")")
                Divider().background(Color.white.opacity(0.12))
                row("Device", DeviceInfo.model)
                Divider().background(Color.white.opacity(0.12))
                row("iOS", DeviceInfo.ios)
                Divider().background(Color.white.opacity(0.12))
                row("Status", supported == nil ? "..." : (supported == true ? "OK" : "BLOCKED"))
            }.padding(13).liquidGlass(20, stroke: supported == false ? Color.red.opacity(0.55) : neon.opacity(0.55))
            if supported == true {
                Button { onContinue() } label: { buttonLabel("CONTINUE") }.buttonStyle(PressStyle())
            } else if supported == false {
                Text("Supported: iOS 14.0 - 27.x").font(.system(size: 12)).foregroundColor(.white.opacity(0.5))
                Button { check() } label: { buttonLabel("RETRY") }.buttonStyle(PressStyle())
            }
            Spacer()
        }
        .padding(.horizontal, 23).onAppear(perform: check)
    }
    func row(_ k: String, _ v: String) -> some View {
        HStack { Text(k).font(.system(size: 13)).foregroundColor(.white.opacity(0.55)); Spacer(); Text(v).font(.system(size: 13, weight: .bold)).foregroundColor(.white) }.padding(.vertical, 9)
    }
    func buttonLabel(_ title: String) -> some View {
        HStack { Spacer(); Text(title); Image(systemName: "arrow.right"); Spacer() }
            .font(.system(size: 14, weight: .heavy)).kern(0.6).padding(.vertical, 15)
            .background(LinearGradient(colors: [iceBlue, Color.blue, Color(red: 0.04, green: 0.25, blue: 0.7)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(Capsule()).overlay(Capsule().stroke(Color.white.opacity(0.45), lineWidth: 1)).shadow(color: neon.opacity(0.24), radius: 12, y: 5)
    }
    func check() { supported = nil; DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { supported = DeviceInfo.supported } }
}

extension URLSession {
    func spData(for req: URLRequest) async throws -> (Data, URLResponse) {
        if #available(iOS 15.0, *) { return try await data(for: req) }
        return try await withCheckedThrowingContinuation { c in
            dataTask(with: req) { d, r, e in
                if let e = e { c.resume(throwing: e) }
                else if let r = r { c.resume(returning: (d ?? Data(), r)) }
                else { c.resume(throwing: URLError(.unknown)) }
            }.resume()
        }
    }
}

struct RemoteIcon: View {
    let url: URL
    @State private var img: UIImage?
    private static var cache: [String: UIImage] = [:]
    var body: some View {
        Group {
            if let ui = img { Image(uiImage: ui).resizable().scaledToFill() }
            else {
                Image(systemName: "square.stack.3d.up.fill")
                    .font(.system(size: 22)).foregroundColor(iceBlue)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(RoundedRectangle(cornerRadius: 14).fill(glassFill))
            }
        }
        .frame(width: 53, height: 53).clipShape(RoundedRectangle(cornerRadius: 15))
        .overlay(RoundedRectangle(cornerRadius: 15).stroke(neon.opacity(0.5), lineWidth: 0.9))
        .onAppear { Task { await load() } }
    }
    private func load() async {
        if let c = RemoteIcon.cache[url.absoluteString] { img = c; return }
        guard img == nil else { return }
        guard let (d, r) = try? await URLSession.shared.spData(for: URLRequest(url: url)),
              (r as? HTTPURLResponse)?.statusCode == 200,
              let ui = UIImage(data: d) else { return }
        RemoteIcon.cache[url.absoluteString] = ui
        await MainActor.run { img = ui }
    }
}
