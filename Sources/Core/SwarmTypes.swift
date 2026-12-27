import Foundation

/// What a gate can turn the swarm into.
enum Form: String, CaseIterable, Codable {
    case air, fire, earth, lightning
}

enum EnemyKind: String {
    case imp, brute, hexer
}

struct Spirit {
    let id: Int
    var x, y: Double
    /// Until it can strike again.
    var wait: Double
    /// Hits that the armor still takes.
    var armor: Int
}

struct Enemy {
    let id: Int
    let kind: EnemyKind
    var x, y, hp: Double
    let maxHP: Double
    var wait: Double
    /// A brute with its arms up.
    var warn = 0.0
    /// Lightning holds it for this long.
    var held = 0.0
    /// How fast it slides after a gate threw it.
    var slideX = 0.0, slideY = 0.0
    var isAwake = false
    /// The swarm has already stopped for it once.
    var isMet = false
    /// The leader of a group of brutes. It only looks different.
    var isChief = false
}

/// A ring on the ground that shows where a strike will land.
struct Blast {
    let id: Int
    let x, y, radius: Double
    var left: Double
    let warn: Double
    /// The foe that casts it, or 0 for the shrine.
    var caster: Int

    /// The caster of a spell that a ring of stone broke.
    static let broken = -1
}

/// Air: a blade of wind on its way.
struct Gust {
    let id: Int
    let x: Double
    var y: Double
    /// How far it still flies.
    var left: Double
    let half, power: Double
    /// Every foe is cut only once.
    var struck: [Int] = []
}

/// Fire: an ember in the air.
struct Ember {
    let id: Int
    let fromX, fromY, x, y: Double
    var left: Double
    let radius, power: Double
}

/// Fire: ground that burns.
struct Fire {
    let id: Int
    let x, y, radius: Double
    var left: Double
}

/// A spark of a fallen foe.
struct Soul {
    let id: Int
    var x, y: Double
    var age = 0.0
    var isCaught = false
}

struct Gate {
    let y: Double
    let left, right: Form
    /// The side that takes a part of the swarm and gives one level more, or 0.
    var risk = 0
    /// -1 or 1 after the swarm went through one side.
    var taken = 0
}

struct Barricade {
    let y: Double
    var hp: Double
    let maxHP: Double
}

struct Cord {
    let y: Double
    /// Spirits that it still takes before it tears.
    var bite: Int
    var isCut = false
}

/// The corrupted shrine. `hp` is what is left of the seal in front of it.
struct Shrine {
    let x, y: Double
    var hp: Double
    let maxHP: Double
}

/// A seal that the swarm broke in this run.
struct BrokenSeal {
    let number, stars, spirits: Int
    /// What the essence for it is multiplied by.
    let multiplier: Double
}

/// What a spirit struck.
enum Target: Equatable {
    case foe(EnemyKind), wall, seal
}

/// What happened during one step, for pictures, sounds and vibrations.
enum SwarmEvent {
    case hit(Target, x: Double, y: Double, fromX: Double, fromY: Double)
    case bolt(x: Double, y: Double, fromX: Double, fromY: Double)
    case gust(x: Double, y: Double)
    /// A blade of wind went through something.
    case slice(x: Double, y: Double)
    case toss(x: Double, y: Double)
    case burst(x: Double, y: Double, radius: Double)
    case pulse(x: Double, y: Double, radius: Double)
    case zap
    case kill(EnemyKind, x: Double, y: Double)
    case fade(x: Double, y: Double)
    case block(x: Double, y: Double)
    case warn
    case blast(x: Double, y: Double, radius: Double)
    case shift(Form, x: Double, y: Double, added: Int)
    case link
    case cut(x: Double, y: Double)
    case tear
    case wall(y: Double)
    case soul
    case born(x: Double, y: Double)
    case ritual
    /// The first contact with samurai or a crowd.
    case clash(x: Double, y: Double)
    /// A third of the seal broke.
    case crack(y: Double)
    /// The time ran out before the seal broke.
    case late
    /// The seal at `y` is gone, and the swarm is on its way to the next path.
    case won(x: Double, y: Double, shrineY: Double)
    case lost
}

/// The lasting upgrades that a run starts with.
struct UpgradeLevels: Codable, Equatable {
    var start = 0
    var harvest = 0
    var link = 0

    subscript(kind: Upgrade) -> Int {
        get {
            switch kind {
            case .start: start
            case .harvest: harvest
            case .link: link
            }
        }
        set {
            switch kind {
            case .start: start = newValue
            case .harvest: harvest = newValue
            case .link: link = newValue
            }
        }
    }
}

/// What essence buys. `UPGRADES` in Web/src/rules.js holds the same numbers.
enum Upgrade: String, CaseIterable, Identifiable {
    case start, harvest, link

    var id: String { rawValue }

    var levels: Int { self == .start ? 8 : 6 }

    /// How much one level changes.
    var step: Double {
        switch self {
        case .start: 3
        case .harvest: 0.07
        case .link: 0.12
        }
    }

    /// For the step after `level`.
    func cost(level: Int) -> Int {
        let base = self == .start ? 60.0 : 80.0, grow = self == .start ? 1.5 : 1.55
        return Int((base * pow(grow, Double(level)) / 5).rounded()) * 5
    }
}
