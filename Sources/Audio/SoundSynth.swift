import Foundation

/// Computes every sound that has no recording, and stands in for a recording that cannot be read.
enum SoundSynth {
    static let rate = 44_100.0

    static func samples(for sound: Sound, pitch: Double = 1) -> [Float] {
        let layers = sound.layers
        let total = layers.map { $0.delay + $0.seconds }.max() ?? 0
        var mix = [Double](repeating: 0, count: Int(total * rate))
        for layer in layers { add(layer, pitch: pitch, to: &mix) }
        let loudest = mix.reduce(0) { max($0, abs($1)) }
        guard loudest > 0 else { return [] }
        let drive = sound.drive, limit = tanh(drive)
        return mix.map { Float(tanh($0 / loudest * drive) / limit * sound.peak) }
    }

    private static func add(_ layer: SoundLayer, pitch: Double, to mix: inout [Double]) {
        let first = Int(layer.delay * rate)
        var turn = 0.0, smooth = 0.0
        for index in 0..<Int(layer.seconds * rate) where first + index < mix.count {
            let time = Double(index) / rate
            let glide = layer.start + (layer.end - layer.start) * time / layer.seconds
            let value: Double
            switch layer.wave {
            case .noise, .hiss:
                let now = Double.random(in: -1..<1)
                smooth += (now - smooth) * glide
                value = layer.wave == .noise ? smooth : now - smooth
            case .sine:
                turn = (turn + glide * pitch / rate).truncatingRemainder(dividingBy: 1)
                value = sin(2 * Double.pi * turn)
            case .triangle:
                turn = (turn + glide * pitch / rate).truncatingRemainder(dividingBy: 1)
                value = 4 * abs(turn - 0.5) - 1
            }
            // The short ramps at both ends avoid clicks.
            let fadeIn = min(time / 0.002, 1), fadeOut = min((layer.seconds - time) / 0.006, 1)
            mix[first + index] += value * layer.level * exp(-time / layer.decay) * fadeIn * fadeOut
        }
    }
}
