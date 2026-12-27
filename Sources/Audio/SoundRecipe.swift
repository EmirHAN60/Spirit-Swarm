import Foundation

/// Every sound. Some are recordings from Resources/Audio (`file`), the others are computed from a few layers.
/// `SOUNDS` and `FILES` in Web/src/sound.js hold the same recipes.
enum Sound: String, CaseIterable, Hashable, Sendable {
    case hit, clank, kill, fell, soul, born, fade, shift, air, fire, earth, lightning,
         gust, burst, pulse, zap, link, cut, tear, warn, blast, wall, ritual, tick, alarm, crack, won, late, lost, press, buy

    /// The sounds of a run, the most important ones first.
    static let byWeight: [Sound] = [
        .won, .late, .lost, .crack, .alarm, .ritual, .wall, .shift, .air, .fire, .earth, .lightning, .blast, .burst, .pulse,
        .tick, .zap, .gust, .cut, .link, .warn, .tear, .fell, .kill, .clank, .born, .soul, .fade, .hit
    ]

    /// What is heard often exists in three pitches that take turns, so a fight does not sound like one drill.
    var pitches: [Double] {
        switch self {
        case .hit, .clank, .kill, .soul: [1, 1.09, 0.93]
        case .burst, .zap, .gust, .pulse: [1, 1.06, 0.95]
        default: [1]
        }
    }

    /// The recording that is played, and how: `pitch` is its speed, `peak` its loudest point from 0 to 1.
    /// The computed sound takes its place if the file cannot be read.
    struct File: Sendable {
        let name: String
        var pitch = 1.0
        let peak: Double
    }

    var file: File? {
        switch self {
        case .shift: File(name: "sfx_gate_transition", peak: 0.28)
        case .burst: File(name: "sfx_fire_burst", peak: 0.36)
        case .fire: File(name: "sfx_fire_burst", pitch: 0.9, peak: 0.3)
        case .zap: File(name: "sfx_lightning_snap", peak: 0.3)
        case .lightning: File(name: "sfx_lightning_snap", pitch: 0.9, peak: 0.38)
        case .gust: File(name: "sfx_wind_slash", peak: 0.24)
        case .air: File(name: "sfx_wind_slash", pitch: 0.9, peak: 0.32)
        case .pulse: File(name: "sfx_stone_ward", peak: 0.42)
        case .earth: File(name: "sfx_stone_ward", pitch: 0.9, peak: 0.46)
        case .crack: File(name: "sfx_seal_crack", peak: 0.5)
        case .won: File(name: "sfx_seal_shatter", peak: 0.5)
        case .tick: File(name: "sfx_countdown_tick", peak: 0.22)
        // The last seconds sound higher and louder.
        case .alarm: File(name: "sfx_countdown_tick", pitch: 1.2, peak: 0.42)
        default: nil
        }
    }

    /// How loud each of the pitches is. The differences are small, so a repeated attack sounds alive.
    static let gains = [1, 0.88, 0.94]

    /// The same sound needs a pause, in seconds, so a hundred hits do not become noise and long recordings do not pile up.
    var pause: Double {
        switch self {
        case .burst, .zap, .gust, .pulse: 0.16
        case .hit, .clank: 0.09
        default: 0.055
        }
    }

    /// The loudest point of the computed sound, from 0 to 1.
    var peak: Double {
        switch self {
        case .hit: 0.09
        case .clank: 0.12
        case .kill: 0.14
        case .fell: 0.34
        case .soul: 0.09
        case .born: 0.11
        case .fade: 0.08
        case .shift: 0.28
        case .air: 0.16
        case .fire: 0.2
        case .earth: 0.3
        case .lightning: 0.17
        case .gust: 0.12
        case .burst: 0.24
        case .pulse: 0.27
        case .zap: 0.15
        case .link: 0.17
        case .cut: 0.22
        case .tear: 0.2
        case .warn: 0.09
        case .blast: 0.32
        case .wall: 0.34
        case .ritual: 0.34
        case .tick: 0.15
        case .alarm: 0.3
        case .crack: 0.34
        case .won: 0.4
        case .late: 0.34
        case .lost: 0.26
        case .press: 0.12
        case .buy: 0.2
        }
    }

    /// How hard the sound is driven into its limit. More makes the first blow dense and short.
    var drive: Double {
        switch self {
        case .hit: 2.2
        case .clank: 2.4
        case .kill: 2
        case .fell: 2.6
        case .soul: 1
        case .born: 1
        case .fade: 1
        case .shift: 1.8
        case .air: 1
        case .fire: 2.2
        case .earth: 2.6
        case .lightning: 2.8
        case .gust: 1.2
        case .burst: 2.4
        case .pulse: 2.6
        case .zap: 2.8
        case .link: 1.6
        case .cut: 2
        case .tear: 1.6
        case .warn: 1
        case .blast: 2.6
        case .wall: 2.4
        case .ritual: 2
        case .tick: 1.6
        case .alarm: 1.8
        case .crack: 2.6
        case .won: 2.4
        case .late: 1.8
        case .lost: 1
        case .press: 1
        case .buy: 1
        }
    }

    var layers: [SoundLayer] {
        switch self {
        case .hit: [
            SoundLayer(wave: .hiss, start: 0.55, end: 0.8, delay: 0, seconds: 0.035, decay: 0.008, level: 1),
            SoundLayer(wave: .triangle, start: 760, end: 240, delay: 0, seconds: 0.055, decay: 0.016, level: 0.9),
            SoundLayer(wave: .sine, start: 210, end: 90, delay: 0, seconds: 0.05, decay: 0.02, level: 0.6)
        ]
        case .clank: [
            SoundLayer(wave: .hiss, start: 0.4, end: 0.7, delay: 0, seconds: 0.03, decay: 0.007, level: 1),
            SoundLayer(wave: .triangle, start: 1340, end: 1290, delay: 0, seconds: 0.12, decay: 0.03, level: 0.5),
            SoundLayer(wave: .triangle, start: 2170, end: 2110, delay: 0, seconds: 0.09, decay: 0.02, level: 0.35),
            SoundLayer(wave: .sine, start: 170, end: 70, delay: 0, seconds: 0.09, decay: 0.03, level: 1)
        ]
        case .kill: [
            SoundLayer(wave: .hiss, start: 0.3, end: 0.6, delay: 0, seconds: 0.05, decay: 0.014, level: 0.8),
            SoundLayer(wave: .triangle, start: 420, end: 80, delay: 0, seconds: 0.15, decay: 0.04, level: 1),
            SoundLayer(wave: .noise, start: 0.6, end: 0.1, delay: 0.02, seconds: 0.12, decay: 0.035, level: 0.7)
        ]
        case .fell: [
            SoundLayer(wave: .hiss, start: 0.3, end: 0.6, delay: 0, seconds: 0.06, decay: 0.015, level: 0.8),
            SoundLayer(wave: .sine, start: 150, end: 38, delay: 0, seconds: 0.5, decay: 0.15, level: 1.2),
            SoundLayer(wave: .triangle, start: 620, end: 590, delay: 0, seconds: 0.3, decay: 0.07, level: 0.35),
            SoundLayer(wave: .noise, start: 0.5, end: 0.05, delay: 0.05, seconds: 0.4, decay: 0.1, level: 0.8)
        ]
        case .soul: [
            SoundLayer(wave: .sine, start: 1046.5, end: 1318.51, delay: 0, seconds: 0.13, decay: 0.05, level: 1),
            SoundLayer(wave: .sine, start: 2637, end: 2637, delay: 0.03, seconds: 0.08, decay: 0.025, level: 0.25)
        ]
        case .born: [
            SoundLayer(wave: .sine, start: 783.99, end: 1174.66, delay: 0, seconds: 0.16, decay: 0.06, level: 1),
            SoundLayer(wave: .sine, start: 1567.98, end: 1567.98, delay: 0.05, seconds: 0.14, decay: 0.04, level: 0.4)
        ]
        case .fade: [
            SoundLayer(wave: .sine, start: 420, end: 180, delay: 0, seconds: 0.18, decay: 0.07, level: 1)
        ]
        case .shift: [
            SoundLayer(wave: .sine, start: 120, end: 52, delay: 0, seconds: 0.22, decay: 0.07, level: 1.1),
            SoundLayer(wave: .hiss, start: 0.2, end: 0.7, delay: 0, seconds: 0.05, decay: 0.014, level: 0.7),
            SoundLayer(wave: .triangle, start: 392, end: 784, delay: 0.02, seconds: 0.32, decay: 0.13, level: 0.6),
            SoundLayer(wave: .sine, start: 587.33, end: 1174.66, delay: 0.07, seconds: 0.38, decay: 0.14, level: 0.6)
        ]
        case .air: [
            SoundLayer(wave: .noise, start: 0.08, end: 0.75, delay: 0, seconds: 0.32, decay: 0.18, level: 1),
            SoundLayer(wave: .hiss, start: 0.7, end: 0.3, delay: 0.08, seconds: 0.3, decay: 0.09, level: 0.5)
        ]
        case .fire: [
            SoundLayer(wave: .noise, start: 0.5, end: 0.06, delay: 0, seconds: 0.45, decay: 0.14, level: 1),
            SoundLayer(wave: .hiss, start: 0.3, end: 0.5, delay: 0.05, seconds: 0.05, decay: 0.012, level: 0.8),
            SoundLayer(wave: .hiss, start: 0.3, end: 0.5, delay: 0.14, seconds: 0.04, decay: 0.01, level: 0.6),
            SoundLayer(wave: .hiss, start: 0.3, end: 0.5, delay: 0.19, seconds: 0.04, decay: 0.01, level: 0.5)
        ]
        case .earth: [
            SoundLayer(wave: .sine, start: 95, end: 36, delay: 0, seconds: 0.4, decay: 0.12, level: 1.2),
            SoundLayer(wave: .noise, start: 0.3, end: 0.04, delay: 0, seconds: 0.3, decay: 0.07, level: 0.9),
            SoundLayer(wave: .triangle, start: 210, end: 120, delay: 0.09, seconds: 0.12, decay: 0.03, level: 0.5)
        ]
        case .lightning: [
            SoundLayer(wave: .hiss, start: 0.15, end: 0.8, delay: 0, seconds: 0.09, decay: 0.03, level: 1),
            SoundLayer(wave: .triangle, start: 2400, end: 300, delay: 0, seconds: 0.14, decay: 0.05, level: 0.7),
            SoundLayer(wave: .hiss, start: 0.4, end: 0.8, delay: 0.11, seconds: 0.06, decay: 0.015, level: 0.7)
        ]
        case .gust: [
            SoundLayer(wave: .hiss, start: 0.75, end: 0.35, delay: 0, seconds: 0.2, decay: 0.07, level: 1),
            SoundLayer(wave: .noise, start: 0.1, end: 0.6, delay: 0, seconds: 0.22, decay: 0.09, level: 0.7),
            SoundLayer(wave: .sine, start: 880, end: 1320, delay: 0, seconds: 0.12, decay: 0.04, level: 0.25)
        ]
        case .burst: [
            SoundLayer(wave: .hiss, start: 0.3, end: 0.6, delay: 0, seconds: 0.05, decay: 0.012, level: 0.8),
            SoundLayer(wave: .sine, start: 190, end: 48, delay: 0, seconds: 0.32, decay: 0.09, level: 1.2),
            SoundLayer(wave: .noise, start: 0.55, end: 0.06, delay: 0, seconds: 0.36, decay: 0.1, level: 1),
            SoundLayer(wave: .hiss, start: 0.3, end: 0.5, delay: 0.12, seconds: 0.04, decay: 0.01, level: 0.5)
        ]
        case .pulse: [
            SoundLayer(wave: .sine, start: 110, end: 40, delay: 0, seconds: 0.36, decay: 0.11, level: 1.3),
            SoundLayer(wave: .noise, start: 0.25, end: 0.04, delay: 0, seconds: 0.24, decay: 0.06, level: 0.9),
            SoundLayer(wave: .triangle, start: 240, end: 130, delay: 0.06, seconds: 0.08, decay: 0.02, level: 0.5),
            SoundLayer(wave: .triangle, start: 190, end: 110, delay: 0.12, seconds: 0.08, decay: 0.02, level: 0.4)
        ]
        case .zap: [
            SoundLayer(wave: .hiss, start: 0.15, end: 0.85, delay: 0, seconds: 0.07, decay: 0.02, level: 1),
            SoundLayer(wave: .triangle, start: 3000, end: 420, delay: 0, seconds: 0.1, decay: 0.035, level: 0.8),
            SoundLayer(wave: .hiss, start: 0.4, end: 0.8, delay: 0.06, seconds: 0.04, decay: 0.01, level: 0.6),
            SoundLayer(wave: .triangle, start: 2200, end: 500, delay: 0.06, seconds: 0.07, decay: 0.02, level: 0.4)
        ]
        case .link: [
            SoundLayer(wave: .triangle, start: 196, end: 392, delay: 0, seconds: 0.3, decay: 0.14, level: 1),
            SoundLayer(wave: .sine, start: 1174.66, end: 1567.98, delay: 0.05, seconds: 0.25, decay: 0.08, level: 0.5),
            SoundLayer(wave: .hiss, start: 0.7, end: 0.4, delay: 0, seconds: 0.12, decay: 0.03, level: 0.4)
        ]
        case .cut: [
            SoundLayer(wave: .hiss, start: 0.5, end: 0.9, delay: 0, seconds: 0.09, decay: 0.022, level: 1),
            SoundLayer(wave: .triangle, start: 1100, end: 200, delay: 0, seconds: 0.15, decay: 0.04, level: 0.8),
            SoundLayer(wave: .sine, start: 140, end: 60, delay: 0.02, seconds: 0.12, decay: 0.04, level: 0.8)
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
            SoundLayer(wave: .hiss, start: 0.25, end: 0.5, delay: 0, seconds: 0.05, decay: 0.012, level: 0.8),
            SoundLayer(wave: .sine, start: 150, end: 36, delay: 0, seconds: 0.5, decay: 0.14, level: 1.2),
            SoundLayer(wave: .noise, start: 0.5, end: 0.04, delay: 0, seconds: 0.4, decay: 0.09, level: 0.9)
        ]
        case .wall: [
            SoundLayer(wave: .hiss, start: 0.3, end: 0.6, delay: 0, seconds: 0.07, decay: 0.016, level: 0.9),
            SoundLayer(wave: .sine, start: 130, end: 40, delay: 0, seconds: 0.45, decay: 0.13, level: 1.1),
            SoundLayer(wave: .noise, start: 0.7, end: 0.05, delay: 0, seconds: 0.55, decay: 0.13, level: 1),
            SoundLayer(wave: .triangle, start: 330, end: 150, delay: 0.09, seconds: 0.09, decay: 0.02, level: 0.6),
            SoundLayer(wave: .triangle, start: 270, end: 120, delay: 0.17, seconds: 0.09, decay: 0.02, level: 0.5)
        ]
        case .ritual: [
            SoundLayer(wave: .sine, start: 110, end: 52, delay: 0, seconds: 0.5, decay: 0.16, level: 1.2),
            SoundLayer(wave: .noise, start: 0.35, end: 0.05, delay: 0, seconds: 0.09, decay: 0.025, level: 0.8),
            SoundLayer(wave: .sine, start: 110, end: 48, delay: 0.26, seconds: 0.7, decay: 0.2, level: 1.3),
            SoundLayer(wave: .noise, start: 0.35, end: 0.05, delay: 0.26, seconds: 0.09, decay: 0.025, level: 0.8)
        ]
        case .tick: [
            SoundLayer(wave: .triangle, start: 880, end: 860, delay: 0, seconds: 0.07, decay: 0.018, level: 1),
            SoundLayer(wave: .hiss, start: 0.5, end: 0.8, delay: 0, seconds: 0.02, decay: 0.005, level: 0.6)
        ]
        case .alarm: [
            SoundLayer(wave: .triangle, start: 1174.66, end: 1140, delay: 0, seconds: 0.09, decay: 0.03, level: 1),
            SoundLayer(wave: .triangle, start: 1174.66, end: 1140, delay: 0.14, seconds: 0.11, decay: 0.035, level: 1),
            SoundLayer(wave: .sine, start: 110, end: 55, delay: 0, seconds: 0.22, decay: 0.07, level: 1.2)
        ]
        case .crack: [
            SoundLayer(wave: .hiss, start: 0.35, end: 0.85, delay: 0, seconds: 0.12, decay: 0.022, level: 1.1),
            SoundLayer(wave: .sine, start: 160, end: 45, delay: 0, seconds: 0.35, decay: 0.1, level: 1),
            SoundLayer(wave: .triangle, start: 2093, end: 1980, delay: 0, seconds: 0.4, decay: 0.09, level: 0.4),
            SoundLayer(wave: .triangle, start: 3322, end: 3150, delay: 0.02, seconds: 0.3, decay: 0.06, level: 0.3),
            SoundLayer(wave: .hiss, start: 0.6, end: 0.9, delay: 0.09, seconds: 0.06, decay: 0.012, level: 0.7),
            SoundLayer(wave: .hiss, start: 0.6, end: 0.9, delay: 0.16, seconds: 0.05, decay: 0.01, level: 0.5)
        ]
        case .won: [
            SoundLayer(wave: .hiss, start: 0.3, end: 0.9, delay: 0, seconds: 0.35, decay: 0.07, level: 1),
            SoundLayer(wave: .sine, start: 170, end: 32, delay: 0, seconds: 0.9, decay: 0.26, level: 1.4),
            SoundLayer(wave: .noise, start: 0.8, end: 0.05, delay: 0, seconds: 0.8, decay: 0.2, level: 0.8),
            SoundLayer(wave: .triangle, start: 3136, end: 2700, delay: 0.05, seconds: 0.4, decay: 0.08, level: 0.3),
            SoundLayer(wave: .triangle, start: 2489, end: 2200, delay: 0.13, seconds: 0.4, decay: 0.08, level: 0.3),
            SoundLayer(wave: .triangle, start: 3729, end: 3300, delay: 0.2, seconds: 0.35, decay: 0.07, level: 0.25),
            SoundLayer(wave: .sine, start: 293.66, end: 293.66, delay: 0.34, seconds: 1.4, decay: 0.5, level: 0.7),
            SoundLayer(wave: .sine, start: 369.99, end: 369.99, delay: 0.46, seconds: 1.3, decay: 0.5, level: 0.6),
            SoundLayer(wave: .sine, start: 440, end: 440, delay: 0.58, seconds: 1.3, decay: 0.5, level: 0.6),
            SoundLayer(wave: .sine, start: 587.33, end: 587.33, delay: 0.7, seconds: 1.4, decay: 0.55, level: 0.8)
        ]
        case .late: [
            SoundLayer(wave: .sine, start: 98, end: 92, delay: 0, seconds: 1.6, decay: 0.6, level: 1.2),
            SoundLayer(wave: .sine, start: 138.6, end: 130, delay: 0, seconds: 1.4, decay: 0.5, level: 0.7),
            SoundLayer(wave: .sine, start: 233.08, end: 220, delay: 0.02, seconds: 1, decay: 0.3, level: 0.4),
            SoundLayer(wave: .noise, start: 0.2, end: 0.03, delay: 0, seconds: 0.5, decay: 0.15, level: 0.8)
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

extension Form {
    /// Its own voice when a gate gives it to the swarm.
    var sound: Sound {
        switch self {
        case .air: .air
        case .fire: .fire
        case .earth: .earth
        case .lightning: .lightning
        }
    }
}

/// `start` and `end` are pitches in hertz. For noise they are its brightness from 0 to 1, for hiss how much of the deep part is left out.
/// `decay` is the time after which about a third of the volume is left.
struct SoundLayer: Sendable {
    enum Wave: Sendable {
        case sine, triangle, noise, hiss
    }

    let wave: Wave
    let start, end, delay, seconds, decay, level: Double
}
