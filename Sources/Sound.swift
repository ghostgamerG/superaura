import UIKit
import AVFoundation

final class Sound {
    static let shared = Sound()
    private var players: [String: AVAudioPlayer] = [:]

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
        for n in ["enabled", "disabled", "welcome"] {
            guard let u = Bundle.main.url(forResource: n, withExtension: "mp3"),
                  let p = try? AVAudioPlayer(contentsOf: u) else { continue }
            p.prepareToPlay()
            players[n] = p
        }
    }

    var enabled: Bool {
        get { UserDefaults.standard.object(forKey: Obf.kSound) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: Obf.kSound) }
    }

    var game: String {
        get { UserDefaults.standard.string(forKey: Obf.kGame) ?? "th" }
        set { UserDefaults.standard.set(newValue, forKey: Obf.kGame) }
    }

    func toggle(on: Bool) {
        UIImpactFeedbackGenerator(style: on ? .medium : .light).impactOccurred()
        guard enabled else { return }
        play(on ? "enabled" : "disabled")
    }

    func welcome() {
        guard enabled else { return }
        play("welcome")
    }

    private func play(_ n: String) {
        guard let p = players[n] else { return }
        p.currentTime = 0
        p.play()
    }
}