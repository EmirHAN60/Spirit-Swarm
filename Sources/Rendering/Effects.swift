import UIKit

/// A short effect. The list is limited, so a large fight costs no more than a small one.
struct Flash {
    enum Kind {
        /// A line from the start to the target.
        case slash, bolt
        /// A soft light that grows and fades.
        case pop
        /// A ring on the ground that grows and fades.
        case ring
        /// A glowing speck that flies to the target.
        case mote
        /// A tongue of flame.
        case flame
    }

    let kind: Kind
    let x, y: Double
    var toX = 0.0, toY = 0.0
    var size = 0.0
    let color: UIColor
    let seconds: Double
    var age = 0.0

    var share: Double { min(1, age / seconds) }
}

/// Turns what happened in the rules into short effects. They never change the rules.
struct Effects {
    private(set) var flashes: [Flash] = []
    private(set) var shake = 0.0
    /// The game stands still for this long, so a heavy hit is felt.
    private(set) var pause = 0.0
    /// Follows the setting "Reduce Motion".
    var isCalm = false
    private var time = 0.0
    private var lastPause = -1.0
    private let most = 130

    mutating func note(_ events: [SwarmEvent], form: Form?) {
        let color = Theme.tint(form)
        for event in events {
            switch event {
            case .hit(let x, let y, let fromX, let fromY):
                guard flashes.count < 60 else { continue }
                add(Flash(kind: .slash, x: fromX, y: fromY, toX: x, toY: y, size: 6, color: color, seconds: 0.14))
                switch form {
                case .fire: add(Flash(kind: .flame, x: x + (fromX - x) * 0.3, y: y, toX: fromX, size: 0.9, color: .white, seconds: 0.34))
                case .earth: add(Flash(kind: .pop, x: x, y: y, size: 46, color: Theme.dust, seconds: 0.26))
                default: add(Flash(kind: .pop, x: x, y: y, size: 24, color: color, seconds: 0.12))
                }
            case .bolt(let x, let y, let fromX, let fromY):
                add(Flash(kind: .bolt, x: fromX, y: fromY, toX: x, toY: y, size: 18, color: Theme.bolt, seconds: 0.2))
            case .kill(let kind, let x, let y):
                let isBrute = kind == .brute
                add(Flash(kind: .pop, x: x, y: y, size: isBrute ? 130 : 44, color: Theme.lime, seconds: 0.35))
                scatter(x, y, count: isBrute ? 12 : 3, color: Theme.soul)
                guard isBrute else { continue }
                stop(0.07)
                jolt(1)
                add(Flash(kind: .ring, x: x, y: y, size: 230, color: Theme.lime, seconds: 0.4))
            case .fade(let x, let y):
                add(Flash(kind: .pop, x: x, y: y, size: 26, color: .white, seconds: 0.4))
            case .block(let x, let y):
                add(Flash(kind: .pop, x: x, y: y, size: 22, color: Theme.tint(.earth), seconds: 0.25))
            case .blast(let x, let y, let radius):
                add(Flash(kind: .pop, x: x, y: y, size: radius * 2.6, color: Theme.lime, seconds: 0.4))
                scatter(x, y, count: 7, color: Theme.lime)
                jolt(1)
            case .shift(let form, let x, let y, _):
                add(Flash(kind: .ring, x: x, y: y, size: 300, color: Theme.tint(form), seconds: 0.6))
                scatter(x, y, count: 16, color: Theme.tint(form))
            case .obelisk(let form, let x, let y):
                add(Flash(kind: .ring, x: x, y: y, size: 320, color: Theme.tint(form), seconds: 0.8))
                scatter(x, y, count: 12, color: Theme.tint(form))
                stop(0.06)
                jolt(0.7)
            case .cut(let x, let y):
                add(Flash(kind: .slash, x: -150, y: y, toX: 150, toY: y, size: 16, color: Theme.pale(form), seconds: 0.3))
                scatter(x, y, count: 9, color: color)
                jolt(0.45)
            case .tear:
                jolt(0.45)
            case .wall(let y):
                stop(0.08)
                jolt(1.2)
                for x in [-120.0, -60, 0, 60, 120] {
                    add(Flash(kind: .pop, x: x, y: y, size: 90, color: Theme.tint(.fire), seconds: 0.5))
                    scatter(x, y, count: 4, color: Theme.ember)
                }
            case .born(let x, let y):
                add(Flash(kind: .pop, x: x, y: y, size: 34, color: color, seconds: 0.3))
            case .open(let x, let y), .won(let x, let y):
                stop(0.1)
                jolt(1.6)
                scatter(x, y, count: 20, color: .white)
                add(Flash(kind: .ring, x: x, y: y, size: 460, color: .white, seconds: 1))
            case .warn, .link, .soul, .ritual, .lost:
                break
            }
        }
    }

    private mutating func add(_ flash: Flash) {
        if flashes.count < most { flashes.append(flash) }
    }

    private mutating func scatter(_ x: Double, _ y: Double, count: Int, color: UIColor) {
        for index in 0..<count {
            let turn = Double(index) * 2.4 + x, far = 26 + abs(Double(index) * 17 + y).truncatingRemainder(dividingBy: 30)
            add(Flash(
                kind: .mote, x: x, y: y, toX: x + cos(turn) * far, toY: y + sin(turn) * far * 0.7,
                size: 11, color: color, seconds: 0.35 + Double(index % 4) * 0.07
            ))
        }
    }

    private mutating func jolt(_ strength: Double) {
        if !isCalm { shake = max(shake, strength) }
    }

    /// Not more often than three times a second, so a long fight still flows.
    private mutating func stop(_ seconds: Double) {
        guard time - lastPause > 0.3 else { return }
        pause = seconds
        lastPause = time
    }

    /// Real time, also while the game stands still.
    mutating func wait(_ dt: Double) { pause = max(0, pause - dt) }

    mutating func age(_ dt: Double) {
        time += dt
        shake = max(0, shake - dt * 5)
        for index in flashes.indices { flashes[index].age += dt }
        flashes.removeAll { $0.age >= $0.seconds }
    }
}
