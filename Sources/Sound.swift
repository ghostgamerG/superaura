import UIKit
import AVFoundation

final class Sound {
    static let shared = Sound()

    var enabled: Bool {
        get { UserDefaults.standard.object(forKey: Obf.kSound) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: Obf.kSound) }
    }

    var game: String {
        get { UserDefaults.standard.string(forKey: Obf.kGame) ?? "th" }
        set { UserDefaults.standard.set(newValue, forKey: Obf.kGame) }
    }

    private let voice = AVSpeechSynthesizer()
    func welcome() {
        guard !UserDefaults.standard.bool(forKey: "welcomedV2"), enabled else { return }
        speak("Login successful. Welcome back to Super Proxy!")
        UserDefaults.standard.set(true, forKey: "welcomedV2")
    }
    func toggle(on: Bool) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if enabled { speak(on ? "Enabled!" : "Disabled!") }
    }
    private func speak(_ message: String) {
        let u = AVSpeechUtterance(string: message)
        u.voice = AVSpeechSynthesisVoice.speechVoices().first {
            $0.language == "en-US" && $0.gender == .female
        } ?? AVSpeechSynthesisVoice(language: "en-US")
        u.pitchMultiplier = 1.13
        u.rate = 0.48
        voice.speak(u)
    }
}
