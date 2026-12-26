import SpriteKit

/// A short effect. The list is limited, so a large fight costs no more than a small one.
struct Flash {
    enum Kind {
        /// A line from the start to the target.
        case slash, bolt
        /// A soft light that grows and fades.
        case pop
        /// A ring on the ground that grows and fades.
        case ring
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

/// Turns what happened in the rules into short effects.
struct Effects {
    private(set) var flashes: [Flash] = []
    private(set) var shake = 0.0
    private let most = 90

    mutating func note(_ events: [SwarmEvent], form: Form?) {
        for event in events {
            switch event {
            case .hit(let x, let y, let fromX, let fromY):
                guard flashes.count < 70 else { continue }
                add(Flash(kind: .slash, x: fromX, y: fromY, toX: x, toY: y, color: Theme.tint(form), seconds: 0.14))
            case .bolt(let x, let y, let fromX, let fromY):
                add(Flash(kind: .bolt, x: fromX, y: fromY, toX: x, toY: y, color: Theme.bolt, seconds: 0.18))
            case .kill(let kind, let x, let y):
                add(Flash(kind: .pop, x: x, y: y, size: kind == .brute ? 90 : 38, color: Theme.lime, seconds: 0.35))
            case .fade(let x, let y):
                add(Flash(kind: .pop, x: x, y: y, size: 26, color: .white, seconds: 0.4))
            case .block(let x, let y):
                add(Flash(kind: .pop, x: x, y: y, size: 22, color: Theme.tint(.earth), seconds: 0.25))
            case .blast(let x, let y, let radius):
                add(Flash(kind: .pop, x: x, y: y, size: radius * 2.6, color: Theme.lime, seconds: 0.4))
                shake = max(shake, 1)
            case .shift(let form, let x, let y, _):
                add(Flash(kind: .ring, x: x, y: y, size: 260, color: Theme.tint(form), seconds: 0.6))
            case .obelisk(let form, let x, let y):
                add(Flash(kind: .ring, x: x, y: y, size: 320, color: Theme.tint(form), seconds: 0.8))
            case .cut(let x, let y):
                add(Flash(kind: .ring, x: x, y: y, size: 200, color: .white, seconds: 0.4))
            case .wall(let y):
                shake = max(shake, 1)
                for x in [-120.0, -60, 0, 60, 120] {
                    add(Flash(kind: .pop, x: x, y: y, size: 80, color: Theme.tint(.fire), seconds: 0.5))
                }
            case .born(let x, let y):
                add(Flash(kind: .pop, x: x, y: y, size: 34, color: Theme.tint(form), seconds: 0.3))
            case .open(let x, let y), .won(let x, let y):
                shake = 1.6
                add(Flash(kind: .ring, x: x, y: y, size: 460, color: .white, seconds: 1))
            case .warn, .link, .tear, .soul, .ritual, .lost:
                break
            }
        }
    }

    private mutating func add(_ flash: Flash) {
        if flashes.count < most { flashes.append(flash) }
    }

    mutating func age(_ dt: Double) {
        shake = max(0, shake - dt * 3)
        for index in flashes.indices { flashes[index].age += dt }
        flashes.removeAll { $0.age >= $0.seconds }
    }
}
