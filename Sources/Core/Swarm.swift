import Foundation

/// The rules of one run, without any drawing. `Swarm` in Web/src/rules.js does the same, step by step.
/// y grows in walking direction.
struct Swarm {
    enum Phase: String {
        case path, ritual, won, lost
    }

    let stage: Stage
    let levels: UpgradeLevels
    /// Where the path ends and the ritual begins.
    let arena: Double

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
    var shrine: Shrine
    /// The seal stands across the whole lane in front of the shrine.
    let sealY: Double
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
    var waveIn = 0.4, castIn = 2.4
    var waves = 0
    var random: SeededRandom
    private var lastID = 0

    init(number: Int, levels: UpgradeLevels = UpgradeLevels()) {
        let stage = Stage.numbered(number)
        self.stage = stage
        self.levels = levels
        arena = stage.length
        random = SeededRandom(seed: UInt32(truncatingIfNeeded: number * 7919 + 17))
        let hp = stage.shrineHP * stage.corruption.squareRoot()
        shrine = Shrine(x: 0, y: stage.length + GameConfig.Ritual.shrineY, hp: hp, maxHP: hp)
        sealY = stage.length + GameConfig.Ritual.sealY
        grow(GameConfig.Swarm.start + Int(Upgrade.start.step) * levels.start, x: 0, y: 0)
        for item in stage.items { place(item) }
    }

    // MARK: Reading

    var count: Int { spirits.count }
    var isOver: Bool { phase == .won || phase == .lost }
    var spacing: Double { GameConfig.Swarm.gathered + (GameConfig.Swarm.spread - GameConfig.Swarm.gathered) * spread }
    var radius: Double { spacing * Double(count).squareRoot() + GameConfig.Swarm.bodies }
    var linkSeconds: Double { GameConfig.Link.seconds * (1 + Upgrade.link.step * Double(levels.link)) }
    var soulsPerSpirit: Double { GameConfig.Soul.perSpirit * (1 - Upgrade.harvest.step * Double(levels.harvest)) }
    /// Where its first row ends, in front of `y`.
    var front: Double { min(radius, 70) * 0.8 }
    /// How much of the seal is broken, from 0 to 1.
    var sealBroken: Double { 1 - max(0, shrine.hp) / shrine.maxHP }
    /// How much of the stage is done, from 0 to 1.
    var share: Double { min(1, y / arena) * 0.7 + 0.3 * sealBroken }
    /// Nothing is left before the shrine, so the swarm hurries there.
    var isPathClear: Bool {
        enemies.isEmpty && walls.allSatisfy { $0.hp <= 0 } && gates.allSatisfy { $0.taken != 0 } && cords.allSatisfy(\.isCut)
    }
    var stars: Int { phase == .won ? 1 + GameConfig.stars.filter { count >= $0 }.count : 0 }

    func isWithin(_ otherX: Double, _ otherY: Double, _ reach: Double) -> Bool {
        let dx = otherX - x, dy = otherY - y
        return dx * dx + dy * dy < reach * reach
    }

    // MARK: Setting up

    mutating func newID() -> Int {
        lastID += 1
        return lastID
    }

    private mutating func place(_ item: PathItem) {
        let hard = stage.corruption
        switch item {
        case .gate(let at, let left, let right):
            gates.append(Gate(y: at, left: left, right: right))
        case .wall(let at, let hp):
            walls.append(Barricade(y: at, hp: hp * hard, maxHP: hp * hard))
        case .cords(let at, let count):
            for index in 0..<count { cords.append(Cord(y: at + Double(index) * GameConfig.Cord.gap, bite: GameConfig.Cord.bite)) }
        case .imps(let at, let count, let x):
            for index in 0..<Int((Double(count) * hard + 0.5).rounded(.down)) {
                let column = Double(index % 6) - 2.5, row = Double(index / 6)
                let impX = min(135, max(-135, x + column * 26 + (random.next() - 0.5) * 12))
                let impY = at + row * 24 + random.next() * 10
                addEnemy(.imp, x: impX, y: impY)
            }
        case .brutes(let at, let xs):
            for x in xs { addEnemy(.brute, x: x, y: at) }
        case .hexers(let at, let xs):
            for x in xs { addEnemy(.hexer, x: x, y: at) }
        }
    }

    mutating func addEnemy(_ kind: EnemyKind, x: Double, y: Double, isAwake: Bool = false) {
        let foe = GameConfig.foe(kind), hp = foe.hp * stage.corruption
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
        if count == 0, phase != .won {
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
