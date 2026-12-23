@preconcurrency import AVFoundation
import Observation
import EmergencyCore

/// Reads the card aloud with the system voices, on the device. Plays even with the ring switch on silent,
/// because the user pressed the button to be heard.
@MainActor @Observable
final class CardSpeaker: NSObject, AVSpeechSynthesizerDelegate {
    private(set) var isSpeaking = false
    @ObservationIgnored private let synthesizer = AVSpeechSynthesizer()

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    /// Returns false when this iPhone has no voice for the card's language. A line in another language
    /// (typed notes) uses that language's voice if there is one.
    @discardableResult
    func speak(_ lines: [SpokenLine]) -> Bool {
        stop()
        guard let first = lines.first, let main = Self.voice(for: first.language) else { return false }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .voicePrompt,
                                                         options: [.duckOthers, .interruptSpokenAudioAndMixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        for line in lines {
            let utterance = AVSpeechUtterance(string: line.text)
            utterance.voice = Self.voice(for: line.language) ?? main
            utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.85
            utterance.postUtteranceDelay = 0.4
            synthesizer.speak(utterance)
        }
        isSpeaking = true
        return true
    }

    private static func voice(for language: String) -> AVSpeechSynthesisVoice? {
        let code = SpokenCard.voiceLanguage(for: language)
        return AVSpeechSynthesisVoice(language: code)
            ?? AVSpeechSynthesisVoice.speechVoices().first { $0.language.hasPrefix(code.prefix(2)) }
    }

    func stop() {
        if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }
        finished()
    }

    private func finished() {
        guard isSpeaking else { return }
        isSpeaking = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let more = synthesizer.isSpeaking
        Task { @MainActor in if !more { self.finished() } }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let more = synthesizer.isSpeaking
        Task { @MainActor in if !more { self.finished() } }
    }
}
