import Foundation

extension Swarm {
    // MARK: Ritual Assault

    mutating func updateRitual(_ dt: Double) {
        typealias Config = GameConfig.Ritual
        let wasOpen = isShrineOpen
        waveIn -= dt
        if waveIn <= 0 {
            waveIn = Config.wave
            waves += 1
            sendWave()
        }
        castIn -= dt
        if castIn <= 0 {
            castIn = Config.cast
            cast(x: x, y: y, radius: Config.smash, warn: Config.warn, by: 0)
            if stage.number > 4, waves % 2 == 0 {
                let castX = min(120, max(-120, x + (random.next() - 0.5) * 170))
                let castY = y + (random.next() - 0.5) * 120
                cast(x: castX, y: castY, radius: Config.smash, warn: Config.warn + 0.25, by: 0)
            }
        }
        if !wasOpen { chargeObelisks(dt) }
        if shrine.hp <= 0 {
            phase = .won
            blasts = []
            events.append(.won(x: shrine.x, y: shrine.y))
        }
    }

    private mutating func sendWave() {
        let size = Double(stage.wave + waves / 3) * stage.corruption.squareRoot()
        for index in 0..<Int((size + 0.5).rounded(.down)) {
            let side = index % 2 == 0 ? -1.0 : 1.0
            let impX = side * (70 + random.next() * 60)
            let impY = shrine.y - 30 + random.next() * 40
            addEnemy(.imp, x: impX, y: impY, isAwake: true)
        }
    }

    /// More spirits charge faster, and the matching form twice as fast. The last light breaks the shield.
    private mutating func chargeObelisks(_ dt: Double) {
        typealias Config = GameConfig.Ritual
        for index in obelisks.indices where !obelisks[index].isLit && isWithin(obelisks[index].x, obelisks[index].y, Config.circle) {
            let match = obelisks[index].form == form ? Config.match : 1
            obelisks[index].charge += (Config.rate + Config.perSpirit * Double(count)) * match * dt
            guard obelisks[index].charge >= Config.need else { continue }
            obelisks[index].charge = Config.need
            obelisks[index].isLit = true
            let obelisk = obelisks[index]
            events.append(.obelisk(obelisk.form, x: obelisk.x, y: obelisk.y))
            for foe in enemies.indices {
                let dx = enemies[foe].x - obelisk.x, dy = enemies[foe].y - obelisk.y
                if dx * dx + dy * dy < Config.burst * Config.burst { enemies[foe].hp -= 6 }
            }
            if isShrineOpen {
                castIn = Config.stun
                events.append(.open(x: shrine.x, y: shrine.y))
            }
            return
        }
    }

    // MARK: Soul Harvest

    mutating func dropSouls(_ amount: Int, x: Double, y: Double) {
        for _ in 0..<amount {
            let soulX = min(145, max(-145, x + (random.next() - 0.5) * GameConfig.Soul.drift))
            let soulY = y + (random.next() - 0.5) * GameConfig.Soul.drift
            souls.append(Soul(id: newID(), x: soulX, y: soulY))
        }
    }

    /// Sparks fly to the swarm and wake new spirits in it, also in the middle of a fight. A spread swarm reaches further.
    mutating func harvest(_ dt: Double) {
        typealias Config = GameConfig.Soul
        let reach = radius + Config.pullGathered + (Config.pullSpread - Config.pullGathered) * spread
        let step = Config.speed * dt
        var isAny = false
        for index in souls.indices {
            souls[index].age += dt
            let dx = x - souls[index].x, dy = y - souls[index].y, far = (dx * dx + dy * dy).squareRoot()
            if souls[index].age > 0.25, far < reach { souls[index].isCaught = true }
            guard souls[index].isCaught else { continue }
            if far > step + 8 {
                souls[index].x += dx / far * step
                souls[index].y += dy / far * step
                continue
            }
            souls[index].age = 99
            isAny = true
            harvested += 1
            soulBank += 1
            if soulBank >= soulsPerSpirit {
                soulBank -= soulsPerSpirit
                if grow(1, x: x, y: y) > 0 { events.append(.born(x: x, y: y)) }
            }
        }
        if isAny { events.append(.soul) }
        souls.removeAll { $0.age >= Config.life }
    }
}
