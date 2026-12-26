import Foundation

/// Every number of the rules. `CONFIG` in Web/src/rules.js holds the same ones: change both, then record the runs again.
/// The path is 300 wide, from -150 to 150. Times are in seconds.
enum GameConfig {
    static let step = 1.0 / 60
    static let lane = 150.0
    static let growth = 0.25
    /// Spirits left for the second and the third star.
    static let stars = [30, 55]

    /// The swarm itself.
    enum Swarm {
        static let start = 20
        static let cap = 120
        static let walk = 100.0
        static let busyWalk = 0.55
        /// While no foe is awake.
        static let briskWalk = 1.25
        static let steer = 620.0
        static let follow = 11.0
        static let gathered = 7.6
        static let spread = 13.5
        static let change = 4.5
        static let bodies = 7.0
        static let edge = 14.0
        static let range = 46.0
        static let cooldown = 0.55
        static let damage = 1.0
        static let revive = 24
        static let reviveCalm = 2.5
    }

    /// What the four forms do.
    enum Form {
        static let maxLevel = 3
        static let power = 0.2
        static let gift = 3
        static let airGift = 7
        static let airShare = 0.18
        static let airWalk = 1.18
        static let airCooldown = 0.68
        static let airDodge = 0.35
        static let fireRadius = 34.0
        static let fireRadiusStep = 7.0
        static let fireSplash = 0.55
        static let fireWall = 4.5
        static let earthPush = 7.0
        static let earthBrute = 2.2
        static let earthMend = 6.0
        static let boltJumps = 2
        static let boltReach = 74.0
        static let boltShare = 0.65
    }

    /// Spirit Link.
    enum Link {
        static let least = 10
        static let ignite = 0.2
        static let seconds = 3.6
        static let restGathered = 9.0
        static let restSpread = 3.6
        static let reach = 20.0
        static let sight = 55.0
        static let damage = 3.5
        static let perSpirit = 0.06
        static let bolt = 1.5
    }

    /// A blast takes at most this many spirits.
    enum Blast {
        static let most = 14
    }

    /// Soul Harvest.
    enum Soul {
        static let perSpirit = 1.7
        static let pullGathered = 26.0
        static let pullSpread = 88.0
        static let speed = 330.0
        static let life = 7.0
        static let drift = 34.0
    }

    /// Barricades.
    enum Wall {
        static let thick = 16.0
        static let souls = 6
    }

    /// Roots across the path.
    enum Cord {
        static let gap = 44.0
        static let bite = 5
    }

    /// The last charge: one seal in front of the shrine, against the clock.
    enum Ritual {
        static let shrineY = 300.0
        static let sealY = 200.0
        /// How fast the swarm runs there.
        static let charge = 190.0
        /// From how far the spirits strike the seal.
        static let leap = 130.0
        static let seconds = 24.0
        /// At least this long after a second chance.
        static let more = 10.0
        static let cracks = 3
        static let souls = 8
        static let burst = 150.0
        static let fire = 1.3
        /// How much harder the Spirit Link burns the seal than a foe.
        static let linked = 6.0
        static let wave = 4.2
        static let cast = 3.1
        static let warn = 1.15
        static let smash = 42.0
        /// The shrine is silent for this long after a crack.
        static let pause = 2.2
    }

    /// What a kind of foe can do. A foe that never strikes an area has no `smash`.
    struct Foe {
        let hp, radius, walk, sight, cooldown: Double
        var reach = 0.0, keep = 0.0, warn = 0.0, smash = 0.0
        let souls: Int
    }

    static func foe(_ kind: EnemyKind) -> Foe {
        switch kind {
        case .imp: imp
        case .brute: brute
        case .hexer: hexer
        }
    }

    private static let imp = Foe(hp: 3, radius: 11, walk: 62, sight: 330, cooldown: 1.25, reach: 15, souls: 1)
    private static let brute = Foe(hp: 46, radius: 27, walk: 20, sight: 330, cooldown: 2.5, reach: 62, warn: 0.85, smash: 50, souls: 9)
    private static let hexer = Foe(hp: 9, radius: 14, walk: 0, sight: 400, cooldown: 2.9, keep: 60, warn: 1.05, smash: 40, souls: 3)
}
