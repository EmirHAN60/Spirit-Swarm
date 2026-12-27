import Foundation

/// The rules of one run, without any drawing. `Swarm` in Web/src/rules.js does the same, step by step.
/// y grows in walking direction.
struct Swarm {
    enum Phase: String {
        case path, ritual, lost
        /// Right after a seal broke: the swarm runs through the shrine to the next path.
        case burst
    }

    /// Why a run ended. The names are also the keys of the words for it.
    enum End: String {
        /// The clock at the seal ran out.
        case late
        /// No spirit was left.
        case lost
    }

    private(set) var stage: Stage
    let levels: UpgradeLevels
    /// Where the present path begins.
    private(set) var origin = 0.0
    /// Where the path ends and the ritual begins.
    private(set) var arena = 0.0

    var phase = Phase.path
    var time = 0.0
    var x = 0.0, y = 0.0
    var targetX = 0.0
    /// A finger is down: the swarm gathers.
    var isHeld = false
    /// 0 is gathered, 1 is spread.
    var spread = 1.0
    var form: Form?
    var level = 0
    var energy = 1.0
    var isLinked = false
    /// While it lasts, nothing hurts the swarm.
    var calm = 0.0

    var spirits: [Spirit] = []
    var enemies: [Enemy] = []
    var blasts: [Blast] = []
    var souls: [Soul] = []
    var gusts: [Gust] = []
    var embers: [Ember] = []
    var fires: [Fire] = []
    var gates: [Gate] = []
    var walls: [Barricade] = []
    var cords: [Cord] = []
    var shrine = Shrine(x: 0, y: 0, hp: 1, maxHP: 1)
    /// The seal stands across the whole lane in front of the shrine.
    private(set) var sealY = 0.0
    /// The seals of this run that are broken.
    private(set) var broken: [BrokenSeal] = []
    /// Grows with every broken seal, and essence with it.
    private(set) var multiplier = 1.0
    /// Where the last freed shrine stands.
    private(set) var passed: (sealY: Double, shrineY: Double)?
    var burstLeft = 0.0
    private(set) var burstSpeed = 0.0
    /// Until the last charge has failed.
    var timeLeft = GameConfig.Ritual.seconds
    /// How many thirds of the seal are broken, up to 2.
    var cracks = 0
    /// What happened in the last step.
    var events: [SwarmEvent] = []

    var harvested = 0, lost = 0, peak = 0
    private(set) var wasRevived = false

    var soulBank = 0.0
    /// Until the next great attack.
    var powerIn = 0.0
    /// For so long the swarm goes at `rushBy` times its pace, right after a gate.
    var rush = 0.0, rushBy = 1.0
    /// For so long a barricade or a brute has held the swarm.
    var blocked = 0.0
    /// How fast the swarm runs without its gates, in units a second.
    var flow = GameConfig.Swarm.travel
    /// So long the first contact with samurai or a crowd still holds the swarm.
    var hold = 0.0
    var waveIn = 0.4, castIn = 2.4
    var waves = 0
    var random: SeededRandom
    private var lastID = 0

    init(number: Int, levels: UpgradeLevels = UpgradeLevels()) {
        stage = Stage.numbered(number)
        self.levels = levels
        random = SeededRandom(seed: UInt32(truncatingIfNeeded: number * 7919 + 17))
        let head = min(GameConfig.Swarm.mostHead, GameConfig.Swarm.head * (number - 1))
        grow(GameConfig.Swarm.start + head + Int(Upgrade.start.step) * levels.start, x: 0, y: 0)
        layPath()
    }

    // MARK: Reading

    var count: Int { spirits.count }
    var isOver: Bool { phase == .lost }
    /// Nothing while the run goes on.
    var end: End? { isOver ? (count > 0 ? .late : .lost) : nil }
    var spacing: Double { GameConfig.Swarm.gathered + (GameConfig.Swarm.spread - GameConfig.Swarm.gathered) * spread }
    var radius: Double { spacing * Double(count).squareRoot() + GameConfig.Swarm.bodies }
    var linkSeconds: Double { GameConfig.Link.seconds * (1 + Upgrade.link.step * Double(levels.link)) }
    /// How often the game became harder: with each broken seal of this run, and with each time that all five paths were walked.
    var heat: Int { broken.count + Stage.cycle(stage.number) }
    /// Multiplies the strength of foes.
    var hard: Double { stage.corruption * (1 + GameConfig.Cycle.hard * Double(broken.count)) }
    /// Multiplies how fast the swarm and its foes are.
    var pace: Double { min(GameConfig.Cycle.mostPace, 1 + GameConfig.Cycle.pace * Double(heat)) }
    /// A new spirit costs more sparks on later paths and in a large swarm, so losses there really hurt.
    var soulsPerSpirit: Double {
        typealias Config = GameConfig.Cycle
        let large = Double(max(0, count - Config.large)) / Config.largeStep
        return GameConfig.Soul.perSpirit * (1 - Upgrade.harvest.step * Double(levels.harvest)) * (1 + Config.souls * Double(heat) + large)
    }
    /// How much of the present path is behind the swarm, from 0 to 1.
    var way: Double { min(1, max(0, (y - origin) / (arena - origin))) }
    /// Where its first row ends, in front of `y`.
    var front: Double { min(radius, 70) * 0.8 }
    /// How much of the seal is broken, from 0 to 1.
    var sealBroken: Double { 1 - max(0, shrine.hp) / shrine.maxHP }
    /// How much of the path and its seal is done, from 0 to 1.
    var share: Double { way * 0.7 + 0.3 * sealBroken }
    /// What the seal is worth if it breaks now.
    var stars: Int { 1 + GameConfig.stars.filter { count >= $0 }.count }

    func isWithin(_ otherX: Double, _ otherY: Double, _ reach: Double) -> Bool {
        let dx = otherX - x, dy = otherY - y
        return dx * dx + dy * dy < reach * reach
    }

    // MARK: Setting up

    mutating func newID() -> Int {
        lastID += 1
        return lastID
    }

    /// Lays out the path of the stage from `origin` on.
    private mutating func layPath() {
        typealias Config = GameConfig.Cycle
        gates = []
        cords = []
        walls = []
        arena = origin + stage.length * GameConfig.Swarm.stretch
        let hp = stage.shrineHP * hard.squareRoot()
        shrine = Shrine(x: 0, y: arena + GameConfig.Ritual.shrineY, hp: hp, maxHP: hp)
        sealY = arena + GameConfig.Ritual.sealY
        timeLeft = max(Config.leastSeconds, GameConfig.Ritual.seconds - Config.seconds * Double(heat))
        cracks = 0
        waveIn = 0.4
        castIn = 2.4
        waves = 0
        for item in stage.items { place(item) }
    }

    private mutating func place(_ item: PathItem) {
        typealias Config = GameConfig.Cycle
        let stretch = GameConfig.Swarm.stretch
        switch item {
        case .gate(let at, let left, let right):
            gates.append(gate(at: origin + at * stretch, left, right))
        case .wall(let at, let base):
            let hp = base * hard.squareRoot()
            walls.append(Barricade(y: origin + at * stretch, hp: hp, maxHP: hp))
        case .cords(let at, let count):
            let bite = min(Config.mostBite, GameConfig.Cord.bite + Config.bite * heat)
            for index in 0..<count { cords.append(Cord(y: origin + at * stretch + Double(index) * GameConfig.Cord.gap, bite: bite)) }
        case .imps(let at, let count, let x):
            for index in 0..<Int((Double(count) * min(Config.crowd, hard) + 0.5).rounded(.down)) {
                let column = Double(index % 6) - 2.5, row = Double(index / 6)
                let impX = min(135, max(-135, x + column * 26 + (random.next() - 0.5) * 12))
                let impY = origin + at * stretch + row * 24 + random.next() * 10
                addEnemy(.imp, x: impX, y: impY)
            }
        case .brutes(let at, let places):
            var xs = places
            if heat >= Config.thirdBrute, xs.count < 3 { xs.append(xs.count == 2 ? 0 : xs[0] < 0 ? 75 : -75) }
            for x in xs {
                addEnemy(.brute, x: x, y: origin + at * stretch)
                // Whoever stands alone or in the middle leads the others.
                enemies[enemies.count - 1].isChief = xs.count == 1 || x == 0
            }
        case .hexers(let at, let xs):
            for x in xs { addEnemy(.hexer, x: x, y: origin + at * stretch) }
        }
    }

    /// The known paths come back with other gates, and one side of every second one has its price.
    private mutating func gate(at y: Double, _ left: Form, _ right: Form) -> Gate {
        guard heat > 0 else { return Gate(y: y, left: left, right: right) }
        let forms = Form.allCases, one = Int(random.next() * 4), step = 1 + Int(random.next() * 3)
        var gate = Gate(y: y, left: forms[one], right: forms[(one + step) % 4])
        if gates.count % 2 == 1 { gate.risk = random.next() < 0.5 ? -1 : 1 }
        return gate
    }

    // MARK: The next cycle

    /// The seal is gone. The swarm bursts through the shrine, and the next path, harder than this one, begins right behind it.
    mutating func breakSeal() {
        typealias Config = GameConfig.Cycle
        broken.append(BrokenSeal(number: stage.number, stars: stars, spirits: count, multiplier: multiplier))
        events.append(.won(x: shrine.x, y: sealY, shrineY: shrine.y))
        for index in enemies.indices { enemies[index].hp = 0 }
        blasts = []
        gusts = []
        embers = []
        fires = []
        souls = []
        isLinked = false
        rush = 0
        rushBy = 1
        powerIn = GameConfig.firstPower
        blocked = 0
        hold = 0
        passed = (sealY, shrine.y)
        multiplier = min(Config.mostMultiplier, multiplier + Config.multiplier)
        energy = 1
        calm = Config.burst + Config.calm
        phase = .burst
        burstLeft = Config.burst
        origin = shrine.y + Config.beyond
        burstSpeed = (origin - y) / Config.burst
        stage = Stage.numbered(stage.number + 1)
        layPath()
        grow(Config.gift, x: x, y: y)
    }

    /// The next path has begun, and the freed shrine is out of sight.
    mutating func endBurst() {
        phase = .path
        passed = nil
        flow = GameConfig.Swarm.mostTravel
    }

    mutating func addEnemy(_ kind: EnemyKind, x: Double, y: Double, isAwake: Bool = false) {
        let foe = GameConfig.foe(kind), hp = foe.hp * hard
        let wait = foe.cooldown * (0.4 + 0.6 * random.next())
        enemies.append(Enemy(id: newID(), kind: kind, x: x, y: y, hp: hp, maxHP: hp, wait: wait, isAwake: isAwake))
    }

    @discardableResult
    mutating func grow(_ amount: Int, x: Double, y: Double) -> Int {
        var added = 0
        while added < amount, count < GameConfig.Swarm.cap {
            let bornX = x + (random.next() - 0.5) * 8
            let bornY = y + (random.next() - 0.5) * 8
            let wait = random.next() * GameConfig.Swarm.cooldown
            spirits.append(Spirit(id: newID(), x: bornX, y: bornY, wait: wait, armor: form == .earth ? 1 : 0))
            added += 1
        }
        peak = max(peak, count)
        return added
    }

    // MARK: One step

    /// Moves on by `GameConfig.step`. `dx` is how far the finger went sideways since the last step, in path units.
    mutating func advance(dx: Double, isHeld: Bool) {
        events.removeAll(keepingCapacity: true)
        guard !isOver else { return }
        let dt = GameConfig.step
        time += dt
        calm = max(0, calm - dt)
        self.isHeld = isHeld
        spread = min(1, max(0, spread + (isHeld ? -1 : 1) * GameConfig.Swarm.change * dt))
        move(dx: dx, dt: dt)
        follow(dt)
        passGates()
        updateLink(dt)
        crossCords()
        attack(dt)
        usePower(dt)
        movePowers(dt)
        moveEnemies(dt)
        updateBlasts(dt)
        if phase == .ritual { updateRitual(dt) }
        harvest(dt)
        bury()
        if count == 0 {
            phase = .lost
            events.append(.lost)
        }
    }

    // MARK: A second chance

    mutating func revive() {
        guard phase == .lost, !wasRevived else { return }
        wasRevived = true
        phase = y >= arena ? .ritual : .path
        blasts = []
        calm = GameConfig.Swarm.reviveCalm
        energy = 1
        timeLeft = max(timeLeft, GameConfig.Ritual.more)
        // Whatever stood closest is thrown away from the new swarm.
        for index in enemies.indices where enemies[index].kind == .imp && isWithin(enemies[index].x, enemies[index].y, 120) {
            enemies[index].hp = 0
        }
        grow(GameConfig.Swarm.revive, x: x, y: y)
    }
}
