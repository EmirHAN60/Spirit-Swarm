import AVFoundation

/// Reads the recordings in Resources/Audio. Tools/trim-audio.py has cut and leveled them.
enum SoundFile {
    /// The samples of a sound in one of its pitches, or nothing if the file is missing or cannot be read.
    static func samples(for sound: Sound, turn: Int, in bundle: Bundle = .main) -> [Float]? {
        guard let file = sound.file, let recording = read(file.name, in: bundle), !recording.isEmpty else { return nil }
        let speed = file.pitch * sound.pitches[turn], loudest = recording.reduce(0) { max($0, abs($1)) }
        guard loudest > 0 else { return nil }
        let level = Float(file.peak * Sound.gains[turn % Sound.gains.count]) / loudest
        // A higher pitch is a faster way through the recording.
        return (0..<Int(Double(recording.count - 1) / speed)).map { index in
            let place = Double(index) * speed, low = Int(place), part = Float(place - Double(low))
            return (recording[low] * (1 - part) + recording[low + 1] * part) * level
        }
    }

    /// Mono at the rate of the sound engine. Any other file is refused, because it would play at a wrong speed.
    private static func read(_ name: String, in bundle: Bundle) -> [Float]? {
        guard let url = bundle.url(forResource: name, withExtension: "wav"), let file = try? AVAudioFile(forReading: url),
              file.processingFormat.sampleRate == SoundSynth.rate, file.processingFormat.channelCount == 1, file.length > 1,
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
              (try? file.read(into: buffer)) != nil, let channel = buffer.floatChannelData?[0] else { return nil }
        return Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
    }
}
