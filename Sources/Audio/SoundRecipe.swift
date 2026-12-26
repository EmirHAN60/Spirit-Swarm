import Foundation

/// Every sound, computed from a few layers. `SOUNDS` in Web/src/sound.js holds the same recipes.
enum Sound: String, CaseIterable, Hashable, Sendable {
    case hit, kill, soul, born, fade, shift, link, cut, tear, warn, blast, wall, obelisk, open, won, lost, press, buy

    /// The sounds of a run, the most important ones first.
    static let byWeight: [Sound] = [
        .won, .open, .lost, .wall, .obelisk, .shift, .blast, .cut, .link, .warn, .tear, .kill, .born, .soul, .fade, .hit
    ]

    /// The loudest point, from 0 to 1.
    var peak: Double {
        switch self {
        case .hit: 0.07
        case .kill: 0.13
        case .soul: 0.09
        case .born: 0.11
        case .fade: 0.08
        case .shift: 0.26
        case .link: 0.16
        case .cut: 0.2
        case .tear: 0.2
        case .warn: 0.09
        case .blast: 0.3
        case .wall: 0.32
        case .obelisk: 0.3
        case .open: 0.34
        case .won: 0.32
        case .lost: 0.26
        case .press: 0.12
        case .buy: 0.2
        }
    }

    var layers: [SoundLayer] {
        switch self {
        case .hit: [
            SoundLayer(wave: .triangle, start: 520, end: 300, delay: 0, seconds: 0.06, decay: 0.02, level: 1),
            SoundLayer(wave: .noise, start: 0.7, end: 0.3, delay: 0, seconds: 0.04, decay: 0.012, level: 0.5)
        ]
        case .kill: [
            SoundLayer(wave: .triangle, start: 340, end: 90, delay: 0, seconds: 0.16, decay: 0.05, level: 1),
            SoundLayer(wave: .noise, start: 0.5, end: 0.1, delay: 0, seconds: 0.12, decay: 0.04, level: 0.8)
        ]
        case .soul: [
            SoundLayer(wave: .sine, start: 1046.5, end: 1318.51, delay: 0, seconds: 0.13, decay: 0.05, level: 1)
        ]
        case .born: [
            SoundLayer(wave: .sine, start: 783.99, end: 1174.66, delay: 0, seconds: 0.16, decay: 0.06, level: 1),
            SoundLayer(wave: .sine, start: 1567.98, end: 1567.98, delay: 0.05, seconds: 0.14, decay: 0.04, level: 0.4)
        ]
        case .fade: [
            SoundLayer(wave: .sine, start: 420, end: 180, delay: 0, seconds: 0.18, decay: 0.07, level: 1)
        ]
        case .shift: [
            SoundLayer(wave: .sine, start: 392, end: 784, delay: 0, seconds: 0.35, decay: 0.16, level: 1),
            SoundLayer(wave: .sine, start: 587.33, end: 1174.66, delay: 0.08, seconds: 0.4, decay: 0.15, level: 0.7),
            SoundLayer(wave: .noise, start: 0.15, end: 0.6, delay: 0, seconds: 0.3, decay: 0.12, level: 0.4)
        ]
        case .link: [
            SoundLayer(wave: .triangle, start: 196, end: 392, delay: 0, seconds: 0.3, decay: 0.14, level: 1),
            SoundLayer(wave: .sine, start: 1174.66, end: 1567.98, delay: 0.05, seconds: 0.25, decay: 0.08, level: 0.5)
        ]
        case .cut: [
            SoundLayer(wave: .noise, start: 0.9, end: 0.2, delay: 0, seconds: 0.14, decay: 0.04, level: 1),
            SoundLayer(wave: .triangle, start: 880, end: 220, delay: 0, seconds: 0.16, decay: 0.05, level: 0.7)
        ]
        case .tear: [
            SoundLayer(wave: .noise, start: 0.4, end: 0.05, delay: 0, seconds: 0.25, decay: 0.08, level: 1),
            SoundLayer(wave: .triangle, start: 160, end: 70, delay: 0, seconds: 0.25, decay: 0.09, level: 0.8)
        ]
        case .warn: [
            SoundLayer(wave: .sine, start: 233.08, end: 311.13, delay: 0, seconds: 0.3, decay: 0.15, level: 1),
            SoundLayer(wave: .sine, start: 246.94, end: 329.63, delay: 0, seconds: 0.3, decay: 0.15, level: 0.6)
        ]
        case .blast: [
            SoundLayer(wave: .sine, start: 130, end: 42, delay: 0, seconds: 0.45, decay: 0.14, level: 1),
            SoundLayer(wave: .noise, start: 0.45, end: 0.04, delay: 0, seconds: 0.4, decay: 0.1, level: 0.9)
        ]
        case .wall: [
            SoundLayer(wave: .noise, start: 0.6, end: 0.05, delay: 0, seconds: 0.6, decay: 0.15, level: 1),
            SoundLayer(wave: .triangle, start: 120, end: 50, delay: 0, seconds: 0.5, decay: 0.15, level: 0.9),
            SoundLayer(wave: .noise, start: 0.8, end: 0.3, delay: 0.12, seconds: 0.2, decay: 0.05, level: 0.5)
        ]
        case .obelisk: [
            SoundLayer(wave: .sine, start: 293.66, end: 293.66, delay: 0, seconds: 0.9, decay: 0.35, level: 1),
            SoundLayer(wave: .sine, start: 440, end: 440, delay: 0.08, seconds: 0.9, decay: 0.3, level: 0.8),
            SoundLayer(wave: .sine, start: 880, end: 880, delay: 0.16, seconds: 0.7, decay: 0.2, level: 0.5)
        ]
        case .open: [
            SoundLayer(wave: .noise, start: 0.9, end: 0.1, delay: 0, seconds: 0.7, decay: 0.2, level: 0.8),
            SoundLayer(wave: .sine, start: 293.66, end: 587.33, delay: 0, seconds: 0.9, decay: 0.4, level: 1),
            SoundLayer(wave: .sine, start: 1174.66, end: 880, delay: 0.1, seconds: 0.6, decay: 0.2, level: 0.5)
        ]
        case .won: [
            SoundLayer(wave: .sine, start: 293.66, end: 293.66, delay: 0, seconds: 1, decay: 0.4, level: 1),
            SoundLayer(wave: .sine, start: 369.99, end: 369.99, delay: 0.14, seconds: 1, decay: 0.4, level: 0.9),
            SoundLayer(wave: .sine, start: 440, end: 440, delay: 0.28, seconds: 1, decay: 0.4, level: 0.9),
            SoundLayer(wave: .sine, start: 587.33, end: 587.33, delay: 0.42, seconds: 1.3, decay: 0.5, level: 1)
        ]
        case .lost: [
            SoundLayer(wave: .sine, start: 293.66, end: 277.18, delay: 0, seconds: 0.6, decay: 0.3, level: 1),
            SoundLayer(wave: .sine, start: 233.08, end: 220, delay: 0.25, seconds: 0.9, decay: 0.4, level: 1)
        ]
        case .press: [
            SoundLayer(wave: .sine, start: 440, end: 660, delay: 0, seconds: 0.08, decay: 0.03, level: 1)
        ]
        case .buy: [
            SoundLayer(wave: .sine, start: 587.33, end: 587.33, delay: 0, seconds: 0.2, decay: 0.07, level: 1),
            SoundLayer(wave: .sine, start: 880, end: 880, delay: 0.07, seconds: 0.3, decay: 0.1, level: 0.9)
        ]
        }
    }
}

/// `start` and `end` are pitches in hertz, or brightness from 0 to 1 for noise.
/// `decay` is the time after which about a third of the volume is left.
struct SoundLayer: Sendable {
    enum Wave: Sendable {
        case sine, triangle, noise
    }

    let wave: Wave
    let start, end, delay, seconds, decay, level: Double
}
