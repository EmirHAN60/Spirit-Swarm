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
        /// A piece that flies up, turns and falls down again.
        case shard
        /// Earth: a ring of blocks on the ground, and slabs that break out of it.
        case ward, slab
        /// Air: a crescent of wind that races ahead, and darts that fly to what they hit.
        case sweep, dart
        /// A painted picture that faces the eye. It can fly to the target.
        case art
    }

    let kind: Kind
    let x, y: Double
    var toX = 0.0, toY = 0.0
    var size = 0.0
    let color: UIColor
    let seconds: Double
    var lift = 0.0, turn = 0.0
    /// How far a picture turns while it is there.
    var spin = 0.0
    var name = ""
    /// It adds its light to what is behind it.
    var isLight = false
    /// It stays with the swarm.
    var isBound = false
    /// Below zero it still waits for its turn.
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
    /// Blows against the seal so far.
    private var blows = 0
    private let most = 130

    /// What the bodies of the swarm answer to.
    private enum Bump { case gate(Form), crack, won }
    private var bump: Bump?
    private var bumpAge = 0.0

    /// How one spirit is squashed or stretched right now, how high it hops and how far it jumps aside.
    struct Shape {
        var wide = 1.0, high = 1.0, lift = 0.0, x = 0.0
    }

    /// At a broken seal everything goes, otherwise only what still waits for its turn.
    mutating func clear(isAll: Bool) {
        if isAll { flashes.removeAll(keepingCapacity: true) } else { flashes.removeAll { $0.age < 0 } }
    }

    mutating func note(_ swarm: Swarm) {
        let form = swarm.form, color = Theme.tint(form)
        for event in swarm.events {
            switch event {
            case .hit(let target, let x, let y, let fromX, let fromY):
                guard flashes.count < 60 else { continue }
                if target == .seal {
                    // The whole swarm strikes here, so only every third blow is shown: the spirits have to stay visible.
                    blows += 1
                    guard blows % 3 == 0 else { continue }
                    if form == .earth {
                        add(paint("crystal", x, y, size: 0.45, up: 12, seconds: 0.3))
                    } else {
                        add(Flash(kind: .pop, x: x, y: y, size: 26, color: .white, seconds: 0.16))
                    }
                }
                // A single spirit strikes in the manner of its form: with a cut, a lick of flame, a flying stone or a spark.
                switch form {
                case .fire: add(Flash(kind: .flame, x: x + (fromX - x) * 0.3, y: y, toX: fromX, size: 0.9, color: .white, seconds: 0.34))
                case .earth:
                    add(Flash(kind: .pop, x: x, y: y, size: 40, color: Theme.dust, seconds: 0.26))
                    add(Flash(
                        kind: .shard, x: fromX, y: fromY, toX: x, toY: y, size: 11, color: Theme.dust, seconds: 0.24, lift: 14, turn: 14
                    ))
                case .lightning: add(Flash(kind: .bolt, x: fromX, y: fromY, toX: x, toY: y, size: 20, color: color, seconds: 0.13))
                case .air: add(Flash(kind: .dart, x: fromX, y: fromY, toX: x, toY: y, color: color, seconds: 0.16))
                case nil: add(Flash(kind: .slash, x: fromX, y: fromY, toX: x, toY: y, size: 6, color: color, seconds: 0.14))
                }
            case .bolt(let x, let y, let fromX, let fromY):
                // The great bolt, twice for a white core, and a web of sparks at every foe.
                for (wide, seconds) in [(84.0, 0.32), (50, 0.24)] {
                    add(Flash(kind: .bolt, x: fromX, y: fromY, toX: x, toY: y, size: wide, color: .white, seconds: seconds))
                }
                add(paint("web", x, y, size: 0.62, up: 26, seconds: 0.3, isLight: true))
                scatter(x, y, count: 3, color: Theme.bolt)
            case .gust(let x, let y):
                add(Flash(kind: .ring, x: x, y: y, size: 120, color: Theme.tint(.air), seconds: 0.25))
            case .slice(let x, let y):
                add(Flash(kind: .slash, x: x - 26, y: y - 8, toX: x + 26, toY: y + 8, size: 12, color: Theme.pale(.air), seconds: 0.2))
                add(paint("swirl", x, y, size: 0.7, up: 22, seconds: 0.3, spin: 1.4, isLight: true))
            case .toss(let x, let y):
                add(Flash(kind: .pop, x: x, y: y, size: 60, color: Theme.tint(.fire), seconds: 0.2))
            case .burst(let x, let y, let radius):
                jolt(0.5)
                add(Flash(kind: .pop, x: x, y: y, size: radius * 2.7, color: Theme.ember, seconds: 0.36))
                add(paint("crescent", x, y, size: radius / 46, seconds: 0.4, turn: -2.4, spin: 2.6))
                scatter(x, y, count: 10, color: Theme.ember)
            case .pulse(let x, let y, let radius):
                jolt(0.8)
                add(Flash(kind: .ward, x: x, y: y, size: radius * 2.1, color: .white, seconds: 0.5))
                add(paint("dome", x, y, size: radius / 62, up: 24, seconds: 0.65, isLight: true, isBound: true))
                // Crystals break out of the bridge where the ring ends.
                for index in 0..<9 {
                    let turn = Double(index) / 9 * 2 * .pi + 0.3, far = radius * 0.82
                    add(Flash(
                        kind: .slab, x: x + cos(turn) * far, y: y + sin(turn) * far, size: 0.6 + Backdrop.number(index, 71) * 0.3,
                        color: .white, seconds: 0.55, name: "crystal"
                    ))
                }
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
                add(paint("orbit", x, y, size: 0.36, up: 14, seconds: 0.3, spin: 1, isLight: true))
            case .blast(let x, let y, let radius):
                add(Flash(kind: .pop, x: x, y: y, size: radius * 2.6, color: Theme.lime, seconds: 0.4))
                scatter(x, y, count: 7, color: Theme.lime)
                jolt(1)
            case .shift(let form, let x, let y, _):
                enter(form, x: x, y: y, swarm: swarm)
                add(Flash(kind: .ring, x: x, y: y, size: 300, color: Theme.tint(form), seconds: 0.6))
                scatter(x, y, count: 16, color: Theme.tint(form))
            case .clash(let x, let y):
                // First contact: the swarm braces itself and strikes.
                hit(.crack)
                stop(0.05)
                jolt(0.7)
                add(Flash(kind: .ring, x: x, y: y, size: 260, color: .white, seconds: 0.35))
            case .crack(let y):
                hit(.crack)
                stop(0.08)
                jolt(1.3)
                shatter(y, count: 10)
                add(paint("sealburst", 0, y, size: 0.55, up: 88, seconds: 0.5, isLight: true))
                add(Flash(kind: .ring, x: 0, y: y, size: 420, color: .white, seconds: 0.6))
            case .late:
                jolt(1.6)
                for size in [360.0, 620] { add(Flash(kind: .ring, x: swarm.x, y: swarm.y, size: size, color: Theme.loss, seconds: 0.8)) }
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
                shatter(y, count: 8, color: Theme.dust)
            case .born(let x, let y):
                add(Flash(kind: .pop, x: x, y: y, size: 34, color: color, seconds: 0.3))
            case .won(let x, let y, let shrineY):
                hit(.won)
                stop(0.16)
                jolt(2.4)
                rainGold(from: y)
                shatter(y, count: 26)
                for place in [y, shrineY] {
                    scatter(x, place, count: 18, color: .white)
                    add(Flash(kind: .ring, x: x, y: place, size: 560, color: Theme.pale(form), seconds: 1.1))
                }
            case .zap, .warn, .link, .soul, .ritual, .lost:
                break
            }
        }
    }

    /// Gold bursts out of the freed shrine and rains over the swarm.
    private mutating func rainGold(from y: Double) {
        add(Flash(kind: .pop, x: 0, y: y, size: 620, color: Theme.warm, seconds: 0.9))
        add(paint("sealburst", 0, y, size: 1.5, up: 96, seconds: 1.2))
        for index in 0..<30 {
            let turn = Backdrop.number(index, 91) - 0.5, far = Backdrop.number(index, 92)
            add(Flash(
                kind: .mote, x: turn * 60, y: y + 20, toX: turn * 420, toY: y + 60 - far * 330, size: 24,
                color: index % 3 == 0 ? .white : Theme.warm, seconds: 0.7 + far * 0.6, age: Double(index % 5) * -0.04
            ))
        }
    }

    // MARK: Gates

    private mutating func hit(_ new: Bump) {
        bump = new
        bumpAge = 0
    }

    /// The swarm goes through a gate: a blink of stillness, a small shake, and what each form does to the bridge ahead.
    private mutating func enter(_ form: Form, x: Double, y: Double, swarm: Swarm) {
        let radius = swarm.radius
        hit(.gate(form))
        lastPause = -1
        stop(0.07)
        let front = y + radius
        switch form {
        case .air:
            jolt(0.6)
            for index in 0..<3 {
                add(Flash(
                    kind: .sweep, x: x, y: front, toX: x * 0.6, toY: front + 370, size: 190 + Double(index) * 30,
                    color: .white, seconds: 0.5, age: Double(index) * -0.07
                ))
            }
            // Two whirlwinds clear the sides, and the wind closes around the swarm.
            for side in [-1.0, 1] {
                var whirl = paint("vortex", x + side * 34, front, size: 1.15, up: 40, seconds: 0.75)
                whirl.toX = side * 112
                whirl.toY = front + 330
                add(whirl)
            }
            add(paint("swirl", x, y, size: radius / 38, up: 14, seconds: 0.42, spin: 2.2, isLight: true, isBound: true))
        case .fire:
            jolt(0.9)
            add(Flash(kind: .pop, x: x, y: y, size: 330, color: Theme.ember, seconds: 0.4))
            for turn in [0, Double.pi] { add(paint("crescent", x, y, size: radius / 36, up: 14, seconds: 0.55, turn: turn, spin: 3, isBound: true)) }
            for index in 0..<12 {
                let turn = Double(index) / 12 * 2 * .pi, far = radius + 24
                add(Flash(kind: .flame, x: x + cos(turn) * far, y: y + sin(turn) * far, size: 1.7, color: .white, seconds: 0.5))
            }
        case .earth:
            jolt(1.5)
            add(Flash(kind: .ward, x: x, y: y, size: radius * 4.4, color: .white, seconds: 0.6))
            add(paint("orbit", x, y, size: radius / 40, up: 18, seconds: 0.6, spin: 1.2, isLight: true, isBound: true))
            // The ground breaks open in a wedge that runs ahead.
            for index in 0..<7 {
                let step = Double(index), middle = x * (1 - step / 9)
                for side in [-1.0, 1] {
                    add(Flash(
                        kind: .slab, x: middle + side * (14 + step * 13), y: front + 16 + step * 44, size: 1.15 - step * 0.06,
                        color: .white, seconds: 0.5, age: step * -0.045
                    ))
                }
            }
        case .lightning:
            jolt(0.9)
            add(Flash(kind: .pop, x: x, y: y, size: 300, color: Theme.tint(.lightning), seconds: 0.22))
            add(paint("web", x, y, size: radius / 32, up: 10, seconds: 0.45, isLight: true, isBound: true))
            for side in [-1.0, 1] {
                var fromX = x, fromY = y
                for index in 1..<5 {
                    let step = Double(index), isOdd = index % 2 == 1
                    let toX = x * (1 - step / 6) + side * (isOdd ? 78 : 26), toY = front + step * 70 - 30
                    add(Flash(
                        kind: .bolt, x: fromX, y: fromY, toX: toX, toY: toY, size: 62,
                        color: .white, seconds: 0.28, age: step * -0.025
                    ))
                    fromX = toX
                    fromY = toY
                }
            }
            electrify(x: x, y: y, swarm: swarm)
        }
    }

    /// Lightning runs on along both railings, and the barricade ahead crackles from the middle to both ends, three times.
    private mutating func electrify(x: Double, y: Double, swarm: Swarm) {
        for side in [-1.0, 1] {
            for index in 0..<6 {
                let step = Double(index), toX = side * (WorldNode.rail - 3 + Double(index % 2) * 6)
                add(Flash(
                    kind: .bolt, x: side * WorldNode.rail, y: y + step * 62, toX: toX, toY: y + (step + 1) * 62, size: 52,
                    color: .white, seconds: 0.24, age: step * -0.05
                ))
            }
        }
        guard let wall = swarm.walls.first(where: { $0.hp > 0 && $0.y > y && $0.y - y < GameConfig.Answer.reach }) else { return }
        for index in 0..<9 {
            let side = Double(index % 3 - 1)
            var net = paint("grid", side * 104, wall.y, size: 1.15, up: 44, seconds: 0.24, isLight: true)
            net.age = -0.06 - Double(index / 3) * 0.16 - abs(side) * 0.06
            add(net)
        }
    }

    /// 1 right after a gate of lightning, 0 soon after.
    var crackle: Double {
        guard case .gate(.lightning) = bump else { return 0 }
        return max(0, 1 - bumpAge / 0.9)
    }

    /// Squash and stretch of one spirit after a gate or a break in the seal. The wave runs from the front of the swarm to its end.
    func shape(of spirit: Spirit, in swarm: Swarm) -> Shape {
        guard let bump else { return Shape() }
        let t = bumpAge - max(0, swarm.y + swarm.radius - spirit.y) * 0.0009
        guard t >= 0, t <= 0.9 else { return Shape() }
        let force = isCalm ? 0.25 : 1, spring = exp(-6 * t) * cos(19 * t) * force
        func hop(_ long: Double) -> Double { t < long ? sin(t / long * .pi) * force : 0 }
        switch bump {
        case .gate(.air): return Shape(wide: 1 - 0.34 * spring, high: 1 + 0.6 * spring, lift: 26 * hop(0.45))
        case .gate(.fire): return Shape(wide: 1 + 0.5 * spring, high: 1 + 0.5 * spring, lift: 10 * hop(0.25))
        case .gate(.earth):
            // Up, and down again as a flat stone.
            guard t >= 0.13 else { return Shape(wide: 0.9, high: 1.15, lift: 30 * hop(0.13)) }
            let land = exp(-7 * (t - 0.13)) * cos(17 * (t - 0.13)) * force
            return Shape(wide: 1 + 0.5 * land, high: 1 - 0.48 * land)
        case .gate(.lightning):
            let side: Double = (Int(t * 28) + spirit.id) % 2 == 0 ? -1 : 1, left = max(0, 1 - t / 0.42) * force
            return Shape(wide: 1 + side * 0.32 * left, high: 1 - side * 0.32 * left, lift: 8 * left, x: side * 9 * left)
        case .crack: return Shape(wide: 1 + 0.36 * spring, high: 1 - 0.34 * spring)
        case .won: return Shape(wide: 1 - 0.3 * spring, high: 1 + 0.55 * spring)
        }
    }

    // MARK: Tools

    /// A painted effect. Its size is a multiple of the picture.
    private func paint(
        _ name: String, _ x: Double, _ y: Double, size: Double, up: Double = 0, seconds: Double, turn: Double = 0, spin: Double = 0,
        isLight: Bool = false, isBound: Bool = false
    ) -> Flash {
        Flash(
            kind: .art, x: x, y: y, toX: x, toY: y, size: size, color: .white, seconds: seconds, lift: up, turn: turn, spin: spin,
            name: name, isLight: isLight, isBound: isBound
        )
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

    /// Pieces along the whole width of the path. Without a color they are glass of the seal.
    private mutating func shatter(_ y: Double, count: Int, color: UIColor = .white) {
        for index in 0..<count {
            let x = (Double(index) / Double(count - 1) - 0.5) * 250, turn = Backdrop.number(index, 61)
            add(Flash(
                kind: .shard, x: x, y: y, toX: x * 1.35 + (turn - 0.5) * 70, toY: y - 40 + Backdrop.number(index, 62) * 150,
                size: 16 + Backdrop.number(index, 63) * 22, color: color, seconds: 0.6 + turn * 0.5, lift: 60 + turn * 110, turn: (turn - 0.5) * 14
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
        bumpAge += dt
        shake = max(0, shake - dt * 5)
        for index in flashes.indices { flashes[index].age += dt }
        flashes.removeAll { $0.age >= $0.seconds }
    }
}
