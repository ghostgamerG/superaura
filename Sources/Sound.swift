import UIKit
import AVFoundation

final class Sound {
    static let shared = Sound()
    private let synthesizer = AVSpeechSynthesizer()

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
        speak(on ? "Enabled!" : "Disabled!")
    }

    func welcome() {
        guard enabled, !UserDefaults.standard.bool(forKey: "superaura.voice.welcomed") else { return }
        UserDefaults.standard.set(true, forKey: "superaura.voice.welcomed")
        speak("Welcome back!")
    }

    private func speak(_ text: String) {
        let utterance = AVSpeechUtterance(string: text)
        let voices = AVSpeechSynthesisVoice.speechVoices()
        utterance.voice = voices.first(where: { $0.language == "en-US" && $0.gender == .female })
            ?? AVSpeechSynthesisVoice(language: "en-US")
        utterance.pitchMultiplier = 1.18
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.92
        utterance.volume = 0.9
        if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }
        synthesizer.speak(utterance)
    }
}
