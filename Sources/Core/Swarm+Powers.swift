import Foundation

/// The great attack that the whole swarm makes together: another one in each form.
extension Swarm {
    mutating func usePower(_ dt: Double) {
        powerIn = max(0, powerIn - dt)
        guard let form, powerIn <= 0, count > 0 else { return }
        let config = GameConfig.power(form), sight = radius + config.sight
        let foe = closestFoe(x: x, y: y, reach: sight, from: form == .earth ? y - 200 : y)
        let wall = walls.firstIndex { $0.hp > 0 && $0.y > y && $0.y - y < sight }
        let isSeal = phase == .ritual && sealY - y < sight
        guard foe != nil || wall != nil || isSeal else { return }
        powerIn = config.every
        let power = (config.damage + config.perSpirit * Double(count)) * (1 + GameConfig.Form.power * Double(level - 1))
        switch form {
        case .air: blow(at: foe, power: power)
        case .fire: toss(at: foe, wall: wall, power: power)
        case .earth: pulse(power, wall: wall, isSeal: isSeal)
        case .lightning: chain(from: foe, power: power, wall: wall, isSeal: isSeal)
        }
    }

    /// The closest foe that is awake and not behind `from`.
    private func closestFoe(x: Double, y: Double, reach: Double, from: Double, struck: [Int] = []) -> Int? {
        var best: Int?
        var near = reach * reach
        for index in enemies.indices {
            let enemy = enemies[index]
            guard enemy.hp > 0, enemy.isAwake, enemy.y >= from, !struck.contains(enemy.id) else { continue }
            let dx = enemy.x - x, dy = enemy.y - y, gap = dx * dx + dy * dy
            if gap < near {
                near = gap
                best = index
            }
        }
        return best
    }

    private mutating func hitWall(_ index: Int, _ damage: Double) {
        guard walls[index].hp > 0 else { return }
        walls[index].hp -= damage
        guard walls[index].hp <= 0 else { return }
        dropSouls(GameConfig.Wall.souls, x: x, y: walls[index].y)
        events.append(.wall(y: walls[index].y))
    }

    // MARK: Air

    /// A crescent of wind that flies ahead and cuts through everything in its way.
    private mutating func blow(at foe: Int?, power: Double) {
        typealias Config = GameConfig.Gust
        let edge = radius * 0.6, startX = foe.map { min(x + edge, max(x - edge, enemies[$0].x)) } ?? x
        let half = Config.half + Config.halfStep * Double(level)
        gusts.append(Gust(id: newID(), x: startX, y: y + edge, left: Config.range, half: half, power: power))
        events.append(.gust(x: startX, y: y + edge))
    }

    private mutating func moveGusts(_ dt: Double) {
        let step = GameConfig.Gust.speed * dt, factor = GameConfig.power(.air).wall
        for index in gusts.indices {
            gusts[index].y += step
            gusts[index].left -= step
            let gust = gusts[index]
            for place in enemies.indices {
                let enemy = enemies[place], radius = GameConfig.foe(enemy.kind).radius
                guard enemy.hp > 0, abs(enemy.y - gust.y) <= radius + 12, abs(enemy.x - gust.x) <= gust.half + radius,
                      !gust.struck.contains(enemy.id) else { continue }
                gusts[index].struck.append(enemy.id)
                enemies[place].hp -= gust.power
                enemies[place].isAwake = true
                events.append(.slice(x: enemy.x, y: enemy.y))
            }
            if let wall = walls.firstIndex(where: { $0.hp > 0 && $0.y > y && gust.y >= $0.y - GameConfig.Wall.thick }) {
                gusts[index].left = 0
                events.append(.slice(x: gust.x, y: walls[wall].y))
                hitWall(wall, gust.power * factor)
            } else if phase == .ritual, gust.y >= sealY {
                gusts[index].left = 0
                events.append(.slice(x: gust.x, y: sealY))
                shrine.hp -= gust.power * GameConfig.Ritual.power
            }
        }
        gusts.removeAll { $0.left <= 0 }
    }

    // MARK: Fire

    /// An ember in a high arc. Planks burn best, so they come first.
    private mutating func toss(at foe: Int?, wall: Int?, power: Double) {
        typealias Config = GameConfig.Ember
        let fromY = y + radius * 0.6
        var goalX = x, goalY = sealY
        if let wall {
            goalY = walls[wall].y
        } else if let foe {
            goalX = enemies[foe].x
            goalY = enemies[foe].y
        }
        embers.append(Ember(
            id: newID(), fromX: x, fromY: fromY, x: goalX, y: goalY, left: Config.flight,
            radius: Config.radius + Config.radiusStep * Double(level), power: power
        ))
        events.append(.toss(x: x, y: fromY))
    }

    /// An ember bursts where it lands and leaves burning ground.
    private mutating func moveEmbers(_ dt: Double) {
        typealias Config = GameConfig.Ember
        for index in embers.indices {
            embers[index].left -= dt
            let ember = embers[index]
            guard ember.left <= 0 else { continue }
            events.append(.burst(x: ember.x, y: ember.y, radius: ember.radius))
            fires.append(Fire(id: newID(), x: ember.x, y: ember.y, radius: ember.radius, left: Config.burnSeconds))
            scorch(ember.x, ember.y, ember.radius, ember.power)
            for wall in walls.indices where abs(walls[wall].y - ember.y) < ember.radius {
                hitWall(wall, ember.power * GameConfig.power(.fire).wall)
            }
            if phase == .ritual, abs(sealY - ember.y) < ember.radius { shrine.hp -= ember.power * GameConfig.Ritual.power }
        }
        embers.removeAll { $0.left <= 0 }
        for index in fires.indices {
            fires[index].left -= dt
            scorch(fires[index].x, fires[index].y, fires[index].radius, Config.burn * dt)
        }
        fires.removeAll { $0.left <= 0 }
    }

    private mutating func scorch(_ x: Double, _ y: Double, _ radius: Double, _ damage: Double) {
        for index in enemies.indices {
            let enemy = enemies[index], reach = radius + GameConfig.foe(enemy.kind).radius * 0.5
            let dx = enemy.x - x, dy = enemy.y - y
            guard enemy.hp > 0, dx * dx + dy * dy < reach * reach else { continue }
            enemies[index].hp -= damage
            enemies[index].isAwake = true
        }
    }

    // MARK: Earth

    /// A ring of stone around the swarm. It throws shadows back, breaks raised arms and spells, and renews the armor.
    private mutating func pulse(_ power: Double, wall: Int?, isSeal: Bool) {
        typealias Config = GameConfig.Ward
        let reach = radius + Config.reach + Config.reachStep * Double(level)
        events.append(.pulse(x: x, y: y, radius: reach))
        for index in enemies.indices {
            let enemy = enemies[index], most = reach + GameConfig.foe(enemy.kind).radius
            let dx = enemy.x - x, dy = enemy.y - y, gap = dx * dx + dy * dy
            guard enemy.hp > 0, gap < most * most else { continue }
            let far = max(1, gap.squareRoot()), push = Config.push * (enemy.kind == .imp ? 1 : Config.heavy)
            enemies[index].hp -= power * (enemy.kind == .brute ? Config.brute : 1)
            enemies[index].isAwake = true
            enemies[index].x = min(135, max(-135, enemy.x + dx / far * push))
            enemies[index].y += dy / far * push
            enemies[index].warn = 0
            for blast in blasts.indices where blasts[blast].caster == enemy.id { blasts[blast].caster = Blast.broken }
        }
        if let wall, walls[wall].y - y < reach + GameConfig.Wall.thick { hitWall(wall, power * GameConfig.power(.earth).wall) }
        if isSeal { shrine.hp -= power * GameConfig.Ritual.power }
        for index in spirits.indices { spirits[index].armor = max(spirits[index].armor, 1) }
    }

    // MARK: Lightning

    /// One bolt that leaps from foe to foe and holds each of them for a moment. The last leap goes into what blocks the way.
    private mutating func chain(from first: Int?, power: Double, wall: Int?, isSeal: Bool) {
        typealias Config = GameConfig.Chain
        var struck: [Int] = [], next = first, atX = x, atY = y + radius * 0.6, strength = power
        events.append(.zap)
        for _ in 0..<(Config.jumps + level) {
            guard let foe = next else { break }
            enemies[foe].hp -= strength
            enemies[foe].held = Config.hold
            let enemy = enemies[foe]
            events.append(.bolt(x: enemy.x, y: enemy.y, fromX: atX, fromY: atY))
            struck.append(enemy.id)
            atX = enemy.x
            atY = enemy.y
            strength *= Config.keep
            next = closestFoe(x: atX, y: atY, reach: Config.leap, from: y - 200, struck: struck)
        }
        if let wall {
            events.append(.bolt(x: atX, y: walls[wall].y, fromX: atX, fromY: atY))
            hitWall(wall, power * GameConfig.power(.lightning).wall)
        } else if isSeal {
            events.append(.bolt(x: atX, y: sealY, fromX: atX, fromY: atY))
            shrine.hp -= power * GameConfig.Ritual.power
        }
    }

    // MARK: What is on its way

    mutating func movePowers(_ dt: Double) {
        moveGusts(dt)
        moveEmbers(dt)
    }
}
