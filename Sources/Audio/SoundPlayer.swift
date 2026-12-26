import AVFoundation
import OSLog

/// Plays the computed sounds. If audio is not available, the game stays silent and keeps working.
@MainActor
final class SoundPlayer {
    var isOn = true

    private let engine = AVAudioEngine()
    private var voices: [AVAudioPlayerNode] = []
    /// Each sound in all of its pitches.
    private var buffers: [Sound: [AVAudioPCMBuffer]] = [:]
    private var turns: [Sound: Int] = [:]
    private var last: [Sound: TimeInterval] = [:]
    private var nextVoice = 0
    /// What happened since the last picture.
    private var heard: Set<Sound> = []
    /// New sounds in one frame.
    private let most = 3
    private var lastStart = -Double.infinity
    private var isAwake = true
    /// The same sound needs a short pause, so a hundred hits do not become noise.
    private let pause = 0.055
    private let log = Logger(subsystem: "SpiritSwarm", category: "sound")

    /// Computes the sounds in the background, then starts the audio engine. Call it once.
    func prepare() {
        Task {
            let samples = await Task.detached(priority: .userInitiated) {
                Dictionary(uniqueKeysWithValues: Sound.allCases.map { sound in (sound, sound.pitches.map { SoundSynth.samples(for: sound, pitch: $0) }) })
            }.value
            connect(samples)
        }
    }

    /// Keeps a sound of the run until the next picture. However often it is told, it counts once.
    func hear(_ sound: Sound) { heard.insert(sound) }

    /// Plays the most important of the kept sounds. Call it once per frame.
    func playHeard() {
        guard !heard.isEmpty else { return }
        var left = most
        for sound in Sound.byWeight where left > 0 && heard.contains(sound) {
            if play(sound) { left -= 1 }
        }
        heard.removeAll(keepingCapacity: true)
    }

    /// Tells whether it was played.
    @discardableResult
    func play(_ sound: Sound) -> Bool {
        let now = ProcessInfo.processInfo.systemUptime
        guard isOn, now - (last[sound] ?? -1) >= (sound == .hit || sound == .clank ? 0.09 : pause),
              let choice = buffers[sound], !choice.isEmpty, startIfNeeded() else {
            return false
        }
        last[sound] = now
        let turn = turns[sound, default: 0]
        turns[sound] = turn + 1
        let voice = voices[nextVoice]
        nextVoice = (nextVoice + 1) % voices.count
        voice.scheduleBuffer(choice[turn % choice.count], at: nil, options: .interrupts)
        voice.play()
        return true
    }

    /// Silent while the app is not in front or an ad covers the game.
    func setAwake(_ isAwake: Bool) {
        self.isAwake = isAwake
        if isAwake {
            _ = startIfNeeded()
        } else if engine.isRunning {
            engine.pause()
        }
    }

    private func connect(_ samples: [Sound: [[Float]]]) {
        // Ambient follows the silent switch and leaves the player's own music running.
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient)
        } catch {
            log.error("Audio session: \(error.localizedDescription)")
        }
        let output = engine.outputNode.outputFormat(forBus: 0)
        guard output.sampleRate > 0, output.channelCount > 0,
              let format = AVAudioFormat(standardFormatWithSampleRate: SoundSynth.rate, channels: 1) else {
            log.info("No audio output, playing without sound")
            return
        }
        voices = (0..<12).map { _ in
            let voice = AVAudioPlayerNode()
            engine.attach(voice)
            engine.connect(voice, to: engine.mainMixerNode, format: format)
            return voice
        }
        buffers = samples.mapValues { $0.compactMap { makeBuffer($0, format: format) } }
        _ = startIfNeeded()
    }

    /// Phone calls and new headphones can stop the engine. This starts it again, at most once a second.
    private func startIfNeeded() -> Bool {
        if engine.isRunning { return true }
        let now = ProcessInfo.processInfo.systemUptime
        guard isAwake, !voices.isEmpty, now - lastStart > 1 else { return false }
        lastStart = now
        do {
            try engine.start()
        } catch {
            log.error("Sound did not start: \(error.localizedDescription)")
        }
        return engine.isRunning
    }

    private func makeBuffer(_ samples: [Float], format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let length = AVAudioFrameCount(samples.count)
        guard length > 0, let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length),
              let channel = buffer.floatChannelData?[0] else { return nil }
        for (index, sample) in samples.enumerated() { channel[index] = sample }
        buffer.frameLength = length
        return buffer
    }
}
