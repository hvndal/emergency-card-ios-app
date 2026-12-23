@preconcurrency import AVFoundation
import Observation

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

    /// Returns false when this iPhone has no voice for the language.
    @discardableResult
    func speak(_ lines: [String], voiceLanguage: String) -> Bool {
        stop()
        let prefix = voiceLanguage.prefix(2)
        guard let voice = AVSpeechSynthesisVoice(language: voiceLanguage)
                ?? AVSpeechSynthesisVoice.speechVoices().first(where: { $0.language.hasPrefix(prefix) })
        else { return false }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .voicePrompt,
                                                         options: [.duckOthers, .interruptSpokenAudioAndMixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        for line in lines {
            let utterance = AVSpeechUtterance(string: line)
            utterance.voice = voice
            utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.85
            utterance.postUtteranceDelay = 0.4
            synthesizer.speak(utterance)
        }
        isSpeaking = !lines.isEmpty
        return true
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
