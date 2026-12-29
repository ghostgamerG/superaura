import SwiftUI

struct SupportView: View {
    let onContinue: () -> Void
    @State private var supported: Bool? = nil

    private var appVer: String { (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "-" }
    private var appBuild: String { (Bundle.main.infoDictionary?["CFBundleVersion"] as? String) ?? "-" }

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            ZStack {
                Circle().fill(neon.opacity(0.14)).frame(width: 128, height: 128).blur(radius: 26)
                Image(systemName: supported == true ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                    .font(.system(size: 64, weight: .light))
                    .foregroundColor(supported == true ? Color.green : iceBlue)
                    .modifier(Pulse(color: supported == true ? .green : neon))
            }
            Text(supported == nil ? "CHECKING VERSION" : (supported == true ? "VERSION VERIFIED" : "UNSUPPORTED VERSION"))
                .font(.system(size: 17, weight: .bold, design: .rounded)).kern(1.2)
                .foregroundColor(supported == nil ? .white : (supported == true ? .green : Color(red: 1, green: 0.45, blue: 0.45)))
            VStack(spacing: 0) {
                row("App", appVer + " (" + appBuild + ")")
                Divider().background(Color.white.opacity(0.1))
                row("Device", DeviceInfo.model)
                Divider().background(Color.white.opacity(0.1))
                row("iOS", DeviceInfo.ios)
                Divider().background(Color.white.opacity(0.1))
                row("Status", supported == nil ? "..." : (supported == true ? "OK" : "BLOCKED"))
            }.padding(13).liquidGlass(20, stroke: supported == false ? Color.red.opacity(0.5) : neon.opacity(0.3))
            if supported == true && UI.shared.vis("continue") {
                Button { onContinue() } label: { buttonLabel(UI.shared.cont) }.buttonStyle(PressStyle())
            } else if supported == false {
                Text("Supported: iOS 14.0 and later").font(.system(size: 11, design: .rounded))
                    .foregroundColor(.white.opacity(0.48))
                if UI.shared.vis("retry") {
                    Button { check() } label: { buttonLabel(UI.shared.retry) }.buttonStyle(PressStyle())
                }
            }
            Spacer()
        }
        .padding(.horizontal, 23).onAppear(perform: check)
    }
    func row(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k).font(.system(size: 13, design: .rounded)).foregroundColor(.white.opacity(0.52))
            Spacer()
            Text(v).font(.system(size: 13, weight: .bold, design: .rounded)).foregroundColor(.white)
        }.padding(.vertical, 9)
    }
    func buttonLabel(_ title: String) -> some View {
        HStack { Spacer(); Text(title); Image(systemName: "arrow.right"); Spacer() }
            .font(.system(size: 14, weight: .bold, design: .rounded)).kern(1.4).padding(.vertical, 15)
            .background(LinearGradient(colors: [iceBlue, Color(red: 0.16, green: 0.61, blue: 0.98), Color(red: 0.10, green: 0.43, blue: 0.82)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).stroke(Color.white.opacity(0.28), lineWidth: 1))
            .shadow(color: neon.opacity(0.24), radius: 12, y: 5)
    }
    func check() {
        supported = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { supported = DeviceInfo.supported }
    }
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
                    .font(.system(size: 20)).foregroundColor(iceBlue)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(RoundedRectangle(cornerRadius: 15).fill(glassFill))
            }
        }
        .frame(width: 50, height: 50).clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).stroke(neon.opacity(0.4), lineWidth: 0.9))
        .onAppear { Task { await load() } }
    }
    private func load() async {
        if let c = RemoteIcon.cache[url.absoluteString] { img = c; return }
        guard img == nil else { return }
        guard let (d, r) = try? await API.shared.net.spData(for: API.shared.iconRequest(url)),
              (r as? HTTPURLResponse)?.statusCode == 200,
              let ui = UIImage(data: d) else { return }
        RemoteIcon.cache[url.absoluteString] = ui
        await MainActor.run { img = ui }
    }
}