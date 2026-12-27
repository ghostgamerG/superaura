import SwiftUI

struct SupportView: View {
    let onContinue: () -> Void
    @State private var supported: Bool? = nil

    private var appVer: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "-"
    }
    private var appBuild: String {
        (Bundle.main.infoDictionary?["CFBundleVersion"] as? String) ?? "-"
    }

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: supported == true ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                .font(.system(size: 64))
                .foregroundColor(supported == true ? .green : .red)
                .modifier(Pulse(color: supported == true ? .green : .red))
            Text(supported == nil ? "CHECKING VERSION" : (supported == true ? "VERSION VERIFIED" : "UNSUPPORTED VERSION"))
                .font(.system(size: 19, weight: .heavy))
                .foregroundColor(supported == nil ? .white : (supported == true ? .green : .red))

            VStack(spacing: 9) {
                row("App", appVer + " (" + appBuild + ")")
                row("Device", DeviceInfo.model)
                row("iOS", DeviceInfo.ios)
                row("Status", supported == nil ? "..." : (supported == true ? "OK" : "BLOCKED"))
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color.black.opacity(0.7)))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke((supported == true ? Color.green : .red).opacity(0.5)))

            if supported == true {
                Button { onContinue() } label: {
                    Text("CONTINUE").font(.system(size: 15, weight: .heavy))
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Color.purple.opacity(0.7)))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(neon, lineWidth: 1.5))
                }
                .buttonStyle(PressStyle())
            } else if supported == false {
                Text("Supported: iOS 14.0 - 27.x")
                    .font(.system(size: 12)).foregroundColor(.gray)
                Button { check() } label: {
                    Text("RETRY").font(.system(size: 14, weight: .heavy))
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(neon, lineWidth: 1.5))
                }
                .buttonStyle(PressStyle())
            }
            Spacer()
        }
        .padding(.horizontal, 24)
        .onAppear(perform: check)
    }

    func row(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k).font(.system(size: 13)).foregroundColor(.gray)
            Spacer()
            Text(v).font(.system(size: 13, weight: .bold))
        }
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
    @State private var data: Data?
    var body: some View {
        Group {
            if let d = data, let ui = UIImage(data: d) {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                ProgressView().progressViewStyle(CircularProgressViewStyle(tint: neon))
            }
        }
        .frame(width: 62, height: 68)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(neon.opacity(0.5)))
        .onAppear { Task { await load() } }
    }
    private func load() async {
        guard data == nil else { return }
        guard let (d, r) = try? await URLSession.shared.spData(for: URLRequest(url: url)),
              (r as? HTTPURLResponse)?.statusCode == 200 else { return }
        await MainActor.run { data = d }
    }
}
