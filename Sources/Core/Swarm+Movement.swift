import Foundation

extension Swarm {
    /// The places in the swarm, from the middle outwards, turned by the golden angle each time.
    static let slots: [(x: Double, y: Double)] = {
        let turnX = -0.7373688780783197, turnY = 0.6754902942615238
        var x = 1.0, y = 0.0
        return (0..<GameConfig.Swarm.cap).map { index in
            let far = (Double(index) + 0.35).squareRoot()
            let slot = (x: x * far, y: y * far)
            let next = x * turnX - y * turnY
            y = x * turnY + y * turnX
            x = next
            return slot
        }
    }()

    mutating func move(dx: Double, dt: Double) {
        typealias Config = GameConfig.Swarm
        let edge = GameConfig.lane - Config.edge, most = Config.steer * dt
        targetX = min(edge, max(-edge, targetX + dx))
        x += min(most, max(-most, targetX - x))
        if phase == .burst {
            y += burstSpeed * dt
            burstLeft -= dt
            if burstLeft <= 0 { endBurst() }
            return
        }
        if phase == .ritual {
            // Nothing stops the last charge before the seal.
            y = max(y, min(y + GameConfig.Ritual.charge * dt, sealY - front))
            return
        }
        walk(dt)
        guard y >= arena else { return }
        phase = .ritual
        y = arena
        blocked = 0
        events.append(.ritual)
    }

    /// Barricades and brutes stop the swarm, and close foes slow it down.
    private mutating func walk(_ dt: Double) {
        let front = self.front
        var speed = GameConfig.Swarm.walk * pace * (form == .air ? GameConfig.Form.airWalk : 1)
        var limit = Double.infinity
        var isBusy = false
        for wall in walls where wall.hp > 0 && wall.y > y {
            limit = min(limit, wall.y - GameConfig.Wall.thick - front)
        }
        let bruteRadius = GameConfig.foe(.brute).radius
        let width = min(radius, 80) * 0.6 + bruteRadius
        for enemy in enemies where enemy.y > y {
            if enemy.isAwake, enemy.y - y < front + 70 { isBusy = true }
            if enemy.kind == .brute, abs(enemy.x - x) < width { limit = min(limit, enemy.y - bruteRadius - front * 0.8) }
        }
        if isBusy {
            speed *= GameConfig.Swarm.busyWalk
        } else if !enemies.contains(where: \.isAwake) {
            speed *= GameConfig.Swarm.briskWalk
        }
        if isPathClear { speed = GameConfig.Ritual.charge }
        if rush > 0 { speed *= rushBy }
        rush = max(0, rush - dt)
        let before = y
        y = max(y, min(y + speed * dt, limit))
        blocked = y > before ? 0 : blocked + dt
    }

    mutating func follow(_ dt: Double) {
        let pull = min(1, GameConfig.Swarm.follow * dt), spacing = self.spacing, edge = GameConfig.lane - 4
        for index in spirits.indices {
            let slot = Self.slots[index]
            let goalX = min(edge, max(-edge, x + slot.x * spacing))
            let goalY = y + slot.y * spacing * 0.9
            spirits[index].x += (goalX - spirits[index].x) * pull
            spirits[index].y += (goalY - spirits[index].y) * pull
        }
    }

    // MARK: Gates

    mutating func passGates() {
        for index in gates.indices where gates[index].taken == 0 && gates[index].y <= y {
            gates[index].taken = x < 0 ? -1 : 1
            let isRisky = gates[index].risk == gates[index].taken
            if isRisky { pay() }
            shift(to: x < 0 ? gates[index].left : gates[index].right, levels: isRisky ? 2 : 1)
        }
    }

    /// The price of a risky gate. No armor helps against it.
    private mutating func pay() {
        for _ in 0..<Int(Double(count) * GameConfig.Cycle.toll) {
            let spirit = spirits.removeLast()
            events.append(.fade(x: spirit.x, y: spirit.y))
            lost += 1
        }
    }

    /// The same form again makes it stronger. Another form starts anew.
    private mutating func shift(to new: Form, levels: Int) {
        typealias Config = GameConfig.Form
        level = min(Config.maxLevel, (form == new ? level : 0) + levels)
        form = new
        powerIn = GameConfig.firstPower
        let armor = new == .earth ? (level > 2 ? 2 : 1) : 0
        for index in spirits.indices { spirits[index].armor = armor }
        let gift = new == .air ? Config.airGift + Int(Double(count) * Config.airShare) : Config.gift
        let added = grow(gift, x: x, y: y)
        events.append(.shift(new, x: x, y: y, added: added))
        answer(new)
    }

    // MARK: Spirit Link

    mutating func updateLink(_ dt: Double) {
        typealias Config = GameConfig.Link
        let radius = self.radius
        var isNear = cords.contains { !$0.isCut && $0.y > y - radius && $0.y - y < radius + Config.sight }
        if !isNear {
            isNear = enemies.contains { $0.isAwake && isWithin($0.x, $0.y, radius + Config.reach + GameConfig.foe($0.kind).radius) }
        }
        let isAtSeal = phase == .ritual && sealY - y < radius + Config.sight
        if isAtSeal { isNear = true }
        let isReady = isHeld && spread < 0.4 && count >= Config.least && energy > (isLinked ? 0 : Config.ignite)
        let was = isLinked
        isLinked = isNear && isReady
        if isLinked, !was { events.append(.link) }
        guard isLinked else {
            energy = min(1, energy + dt / (spread > 0.5 ? Config.restSpread : Config.restGathered))
            return
        }
        energy = max(0, energy - dt / linkSeconds)
        let strength = form == .lightning ? Config.bolt : 1
        let damage = (Config.damage + Config.perSpirit * Double(count)) * strength * dt
        for index in enemies.indices where enemies[index].isAwake {
            let reach = radius + Config.reach + GameConfig.foe(enemies[index].kind).radius
            if isWithin(enemies[index].x, enemies[index].y, reach) { enemies[index].hp -= damage }
        }
        if isAtSeal { strikeSeal(damage * GameConfig.Ritual.linked) }
    }

    /// A linked swarm cuts the roots. Any other swarm pays with spirits until the root tears.
    mutating func crossCords() {
        for index in cords.indices where !cords[index].isCut && cords[index].y - y <= radius + 10 {
            let cordY = cords[index].y
            if isLinked {
                cords[index].isCut = true
                dropSouls(2, x: x, y: cordY)
                events.append(.cut(x: x, y: cordY))
                continue
            }
            var place = count - 1
            while place >= 0, cords[index].bite > 0 {
                if spirits[place].y >= cordY {
                    cords[index].bite -= 1
                    hurt(place, isBlast: false)
                }
                place -= 1
            }
            if cords[index].bite <= 0 {
                cords[index].isCut = true
                events.append(.tear)
            }
        }
    }
}
