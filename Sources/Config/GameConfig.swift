import Foundation

/// Every number of the rules. `CONFIG` in Web/src/rules.js holds the same ones: change both, then record the runs again.
/// The path is 300 wide, from -150 to 150. Times are in seconds.
enum GameConfig {
    static let step = 1.0 / 60
    static let lane = 150.0
    static let growth = 0.25
    /// Spirits left for the second and the third star.
    static let stars = [30, 55]

    /// A broken seal is not the end: the swarm bursts through the shrine and is on the next path at once.
    /// `heat` counts the broken seals of this run and the five paths that were all walked before. It makes everything harder.
    enum Cycle {
        static let burst = 1.2
        static let calm = 0.8
        /// The next path begins this far behind the shrine.
        static let beyond = 60.0
        static let gift = 6
        static let multiplier = 0.5
        static let mostMultiplier = 5.0
        /// For each broken seal of the run.
        static let hard = 0.14
        /// At most this many times the imps.
        static let crowd = 1.6
        static let pace = 0.05
        static let mostPace = 1.35
        /// The clock at the seal loses this much each time.
        static let seconds = 1.0
        static let leastSeconds = 18.0
        static let bite = 1
        static let mostBite = 9
        /// The part of a large swarm that one blast takes.
        static let blast = 0.16
        static let blastStep = 0.02
        static let mostBlast = 0.3
        /// Behind every second gate one side takes this part of the swarm and gives one level more.
        static let toll = 0.2
        /// From this heat on a group of brutes has one more.
        static let thirdBrute = 2
        /// A new spirit costs more sparks on later paths and in a large swarm.
        static let souls = 0.3
        static let large = 40
        static let largeStep = 12.0
    }

    /// The swarm itself.
    enum Swarm {
        static let start = 20
        /// A run that begins at a later cycle has this many more spirits for each cycle it skips.
        static let head = 6
        static let mostHead = 30
        static let cap = 120
        static let walk = 100.0
        static let busyWalk = 0.55
        /// The pace with nothing close ahead. `walk` is only the pace of a fight, so the bridge can rush by without rushing the fights.
        static let travel = 195.0
        static let mostTravel = 250.0
        /// How fast it gets there.
        static let thrust = 420.0
        /// From `far` to `near` before the next foe, barricade or spikes the swarm slows down to the pace of a fight.
        static let near = 60.0
        static let far = 170.0
        /// Foes that are this far behind it still count as close.
        static let behind = 120.0
        /// The paths are this many times as long as their plans, so the fights are as far apart in time as before.
        static let stretch = 1.5
        /// Samurai and crowds hold the swarm for a moment, and meanwhile the spirits in the last row reach them too.
        static let hold = 0.9
        static let holdCrowd = 0.4
        static let crowd = 6
        static let meet = 60.0
        static let holdReach = 40.0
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
        /// After so many seconds in front of the same thing the spirits strike harder, by this share with each further second.
        static let patience = 4.0
        static let fury = 0.3
        static let revive = 24
        static let reviveCalm = 2.5
    }

    /// What the four forms do.
    enum Form {
        static let maxLevel = 3
        static let power = 0.2
        static let gift = 3
        static let airGift = 5
        static let airShare = 0.1
        static let airWalk = 1.18
        static let airCooldown = 0.82
        static let airDodge = 0.35
        static let fireWall = 2.5
        static let earthPush = 3.0
        static let earthBrute = 1.8
    }

    /// The great attack of a form. It comes every `every` seconds, once something is within `sight` of the edge of the swarm.
    struct Power {
        let every, sight, damage, perSpirit: Double
        /// How much harder it hits barricades.
        let wall: Double
    }

    /// Until the first great attack after a gate.
    static let firstPower = 0.3

    static func power(_ form: SpiritSwarm.Form) -> Power {
        switch form {
        case .air: airPower
        case .fire: firePower
        case .earth: earthPower
        case .lightning: lightningPower
        }
    }

    private static let airPower = Power(every: 1.6, sight: 210, damage: 1.5, perSpirit: 0.03, wall: 2)
    private static let firePower = Power(every: 1.15, sight: 150, damage: 3, perSpirit: 0.07, wall: 6)
    private static let earthPower = Power(every: 4.4, sight: 40, damage: 1.8, perSpirit: 0.03, wall: 3)
    private static let lightningPower = Power(every: 1.2, sight: 130, damage: 3.2, perSpirit: 0.055, wall: 3)

    /// What a gate does at once, to the swarm and to everything up to `reach` ahead.
    struct Answer {
        /// The swarm goes at `speed` times its pace for `rush` seconds.
        let rush, speed: Double
        /// These throw the spirits apart or together, before they find their places again.
        let wide, long: Double
        /// How fast it throws foes ahead and aside.
        var push = 0.0, side = 0.0
        var damage = 0.0, wall = 0.0

        static let reach = 440.0
        /// What is left of a throw after each step.
        static let keep = 0.9
        /// Brutes and hexers are thrown only this much.
        static let heavy = 0.3
        static let zigzag = 34.0
        static let hold = 1.2
        static let bolts = 7
    }

    static func answer(_ form: SpiritSwarm.Form) -> Answer {
        switch form {
        case .air: airAnswer
        case .fire: fireAnswer
        case .earth: earthAnswer
        case .lightning: lightningAnswer
        }
    }

    /// The swarm shoots ahead in a long arrow and blows the shadows back and aside.
    private static let airAnswer = Answer(rush: 0.45, speed: 2.2, wide: 0.65, long: 1.7, push: 460, side: 260, wall: 4)
    /// The swarm bursts apart and throws three embers.
    private static let fireAnswer = Answer(rush: 0.3, speed: 1.3, wide: 1.6, long: 1.5, damage: 2.4)
    /// The swarm lands as one block. The ground breaks up ahead, which throws shadows back and cracks planks.
    private static let earthAnswer = Answer(rush: 0.28, speed: 0.15, wide: 0.5, long: 0.5, push: 260, damage: 1, wall: 14)
    /// The spirits jump apart in a zigzag, and everything ahead stands still.
    private static let lightningAnswer = Answer(rush: 0.16, speed: 3, wide: 1, long: 1, damage: 1, wall: 6)

    /// Air: a blade of wind.
    enum Gust {
        static let speed = 430.0
        static let range = 330.0
        static let half = 84.0
        static let halfStep = 12.0
    }

    /// Fire: a bursting ember and the ground that burns after it.
    enum Ember {
        static let flight = 0.45
        static let radius = 54.0
        static let radiusStep = 8.0
        static let burn = 4.5
        static let burnSeconds = 2.2
    }

    /// Earth: a ring of stone.
    enum Ward {
        static let reach = 62.0
        static let reachStep = 8.0
        static let push = 44.0
        /// Brutes and hexers move only this part of it.
        static let heavy = 0.2
        static let brute = 3.0
    }

    /// Lightning: a bolt from foe to foe.
    enum Chain {
        static let jumps = 5
        static let leap = 100.0
        static let keep = 0.88
        static let hold = 0.8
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

    /// A blast takes at most this many spirits, or a part of a large swarm (`Cycle.blast`).
    enum Blast {
        static let most = 14
        /// Of a small swarm it takes only this share, so no single blow ends a run.
        static let share = 0.3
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
        static let fire = 1.2
        static let earth = 1.25
        /// A swarm of this size strikes the seal at full strength. The spirits of a smaller one strike harder there, those of a larger one weaker.
        static let fair = 45.0
        static let leastShare = 0.62
        static let mostShare = 1.6
        /// The last seconds: the clock warns, and the blows against the seal grow up to this strength.
        static let late = 8.0
        static let lastPush = 2.2
        /// From here on the warning is as strong as it gets.
        static let last = 3.0
        /// How much harder the Spirit Link burns the seal than a foe.
        static let linked = 6.0
        /// And how much harder the great attacks do.
        static let power = 7.0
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

    private static let imp = Foe(hp: 3, radius: 11, walk: 62, sight: 330, cooldown: 0.9, reach: 15, souls: 1)
    private static let brute = Foe(hp: 62, radius: 27, walk: 20, sight: 330, cooldown: 2.5, reach: 62, warn: 0.85, smash: 50, souls: 9)
    private static let hexer = Foe(hp: 9, radius: 14, walk: 0, sight: 400, cooldown: 2.9, keep: 60, warn: 1.05, smash: 40, souls: 3)
}
