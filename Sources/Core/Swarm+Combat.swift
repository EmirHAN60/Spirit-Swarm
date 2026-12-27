import Foundation

extension Swarm {
    // MARK: The swarm strikes

    mutating func attack(_ dt: Double) {
        typealias Config = GameConfig.Swarm
        let pause = Config.cooldown * (form == .air ? GameConfig.Form.airCooldown : 1)
        // Whoever is held up for long strikes harder and harder, so even a tiny swarm gets on.
        let fury = 1 + Config.fury * max(0, blocked - Config.patience)
        let power = Config.damage * (1 + GameConfig.Form.power * Double(max(0, level - 1))) * fury
        let range = Config.range + (hold > 0 ? Config.holdReach : 0)
        let wall = walls.firstIndex { $0.hp > 0 && $0.y > y - 40 }
        for index in spirits.indices {
            spirits[index].wait -= dt
            guard spirits[index].wait <= 0 else { continue }
            let spirit = spirits[index]
            if let target = closestEnemy(to: spirit, within: range) {
                strike(target, power: power, by: spirit)
                spirits[index].wait = pause
            } else if let wall, walls[wall].y - spirit.y < Config.range + GameConfig.Wall.thick {
                walls[wall].hp -= power * (form == .fire ? GameConfig.Form.fireWall : 1)
                events.append(.hit(.wall, x: spirit.x, y: walls[wall].y - 8, fromX: spirit.x, fromY: spirit.y))
                spirits[index].wait = pause
                if walls[wall].hp <= 0 {
                    dropSouls(GameConfig.Wall.souls, x: x, y: walls[wall].y)
                    events.append(.wall(y: walls[wall].y))
                    return
                }
            } else if phase == .ritual, sealY - spirit.y < GameConfig.Ritual.leap {
                // Every spirit counts here, also the ones in the last row.
                strikeSeal(power * (form == .fire ? GameConfig.Ritual.fire : form == .earth ? GameConfig.Ritual.earth : 1))
                events.append(.hit(.seal, x: spirit.x, y: sealY - 6, fromX: spirit.x, fromY: spirit.y))
                spirits[index].wait = pause
            }
        }
    }

    private func closestEnemy(to spirit: Spirit, within range: Double) -> Int? {
        var best: Int?
        var near = range
        for index in enemies.indices where enemies[index].hp > 0 {
            let radius = GameConfig.foe(enemies[index].kind).radius, reach = near + radius
            let dx = enemies[index].x - spirit.x, dy = enemies[index].y - spirit.y
            if dx > reach || dx < -reach || dy > reach || dy < -reach { continue }
            let gap = (dx * dx + dy * dy).squareRoot() - radius
            if gap < near {
                near = gap
                best = index
            }
        }
        return best
    }

    private mutating func strike(_ target: Int, power: Double, by spirit: Spirit) {
        typealias Config = GameConfig.Form
        let isBrute = enemies[target].kind == .brute
        events.append(.hit(.foe(enemies[target].kind), x: enemies[target].x, y: enemies[target].y, fromX: spirit.x, fromY: spirit.y))
        enemies[target].hp -= power * (form == .earth && isBrute ? Config.earthBrute : 1)
        enemies[target].isAwake = true
        if form == .earth { enemies[target].y += Config.earthPush * (isBrute ? 0.12 : 1) }
    }

    // MARK: The foes strike

    /// Armor takes the hit first, and air sometimes slips away from a blast.
    mutating func hurt(_ index: Int, isBlast: Bool) {
        guard calm <= 0 else { return }
        let spirit = spirits[index]
        if spirit.armor > 0 {
            spirits[index].armor -= 1
            events.append(.block(x: spirit.x, y: spirit.y))
            return
        }
        if isBlast, form == .air, random.next() < GameConfig.Form.airDodge { return }
        events.append(.fade(x: spirit.x, y: spirit.y))
        lost += 1
        // The outermost spirit takes the free place.
        let last = spirits.removeLast()
        if index < spirits.count { spirits[index] = last }
    }

    mutating func moveEnemies(_ dt: Double) {
        for index in enemies.indices {
            let foe = GameConfig.foe(enemies[index].kind)
            let dx = x - enemies[index].x, dy = y - enemies[index].y
            if !enemies[index].isAwake {
                guard dy > -foe.sight else { continue }
                enemies[index].isAwake = true
            }
            if enemies[index].held > 0 {
                enemies[index].held -= dt
                continue
            }
            enemies[index].wait -= dt * pace
            let far = (dx * dx + dy * dy).squareRoot()
            switch enemies[index].kind {
            case .imp:
                if far > 6 {
                    enemies[index].x += dx / far * foe.walk * pace * dt
                    enemies[index].y += dy / far * foe.walk * pace * dt
                }
                guard enemies[index].wait <= 0,
                      let victim = closestSpirit(x: enemies[index].x, y: enemies[index].y, reach: foe.reach) else { continue }
                enemies[index].wait = foe.cooldown
                hurt(victim, isBlast: false)
            case .brute:
                if enemies[index].warn > 0 {
                    enemies[index].warn -= dt
                    continue
                }
                let gap = far - radius - foe.radius
                if gap > 4 {
                    enemies[index].x += dx / far * foe.walk * pace * dt
                    enemies[index].y += dy / far * foe.walk * pace * dt
                }
                guard enemies[index].wait <= 0, gap < foe.reach * 0.5 else { continue }
                enemies[index].wait = foe.cooldown
                enemies[index].warn = foe.warn
                let step = min(far, foe.radius + foe.smash * 0.55)
                let hitX = enemies[index].x + dx / far * step, hitY = enemies[index].y + dy / far * step
                cast(x: hitX, y: hitY, radius: foe.smash, warn: foe.warn, by: enemies[index].id)
            case .hexer:
                guard enemies[index].wait <= 0, -dy > foe.keep, -dy < foe.sight else { continue }
                enemies[index].wait = foe.cooldown
                cast(x: x, y: y + (phase == .path ? 20 : 0), radius: foe.smash, warn: foe.warn, by: enemies[index].id)
            }
        }
    }

    private func closestSpirit(x: Double, y: Double, reach: Double) -> Int? {
        var best: Int?
        var near = reach * reach
        for index in spirits.indices {
            let dx = spirits[index].x - x, dy = spirits[index].y - y, gap = dx * dx + dy * dy
            if gap < near {
                near = gap
                best = index
            }
        }
        return best
    }

    mutating func cast(x: Double, y: Double, radius: Double, warn: Double, by caster: Int) {
        blasts.append(Blast(id: newID(), x: x, y: y, radius: radius, left: warn, warn: warn, caster: caster))
        events.append(.warn)
    }

    /// A blast fails when the foe that casts it falls first, or when a ring of stone broke the spell.
    mutating func updateBlasts(_ dt: Double) {
        for index in blasts.indices {
            blasts[index].left -= dt
            let blast = blasts[index]
            let isAlone = blast.caster > 0 && !enemies.contains { $0.id == blast.caster && $0.hp > 0 }
            if blast.caster == Blast.broken || isAlone {
                blasts[index].left = -1
                continue
            }
            guard blast.left <= 0 else { continue }
            events.append(.blast(x: blast.x, y: blast.y, radius: blast.radius))
            let part = min(GameConfig.Cycle.mostBlast, GameConfig.Cycle.blast + GameConfig.Cycle.blastStep * Double(heat))
            let most = min(GameConfig.Blast.most, Int((Double(count) * GameConfig.Blast.share).rounded(.up)))
            var left = max(most, Int(Double(count) * part)), place = count - 1
            while place >= 0, left > 0 {
                let dx = spirits[place].x - blast.x, dy = spirits[place].y - blast.y
                if dx * dx + dy * dy < blast.radius * blast.radius {
                    left -= 1
                    hurt(place, isBlast: true)
                }
                place -= 1
            }
        }
        blasts.removeAll { $0.left <= 0 }
    }

    /// Fallen foes leave sparks. Those far behind are forgotten.
    mutating func bury() {
        let behind = y - radius - 130
        var isAny = false
        for index in enemies.indices {
            let enemy = enemies[index]
            if enemy.hp <= 0 {
                isAny = true
                dropSouls(GameConfig.foe(enemy.kind).souls, x: enemy.x, y: enemy.y)
                events.append(.kill(enemy.kind, x: enemy.x, y: enemy.y))
            } else if enemy.y < behind {
                isAny = true
            }
        }
        if isAny { enemies.removeAll { $0.hp <= 0 || $0.y < behind } }
    }
}
