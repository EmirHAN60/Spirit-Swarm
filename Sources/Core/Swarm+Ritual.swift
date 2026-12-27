import Foundation

extension Swarm {
    // MARK: Ritual Assault

    /// One seal, one bar, one clock: it breaks before the time is up, or the run is lost.
    mutating func updateRitual(_ dt: Double) {
        typealias Config = GameConfig.Ritual
        timeLeft = max(0, timeLeft - dt)
        if shrine.hp <= 0 {
            shrine.hp = 0
            return breakSeal()
        }
        if timeLeft <= 0 {
            phase = .lost
            blasts = []
            events.append(.late)
            return
        }
        crackSeal()
        waveIn -= dt
        if waveIn <= 0 {
            waveIn = Config.wave
            waves += 1
            sendWave()
        }
        castIn -= dt
        guard castIn <= 0 else { return }
        castIn = Config.cast
        cast(x: x, y: y, radius: Config.smash, warn: Config.warn, by: 0)
        if stage.number > 4, waves % 2 == 0 {
            let castX = min(120, max(-120, x + (random.next() - 0.5) * 170))
            let castY = y + (random.next() - 0.5) * 60
            cast(x: castX, y: castY, radius: Config.smash, warn: Config.warn + 0.25, by: 0)
        }
    }

    /// A small swarm strikes harder and a large one weaker for each spirit, so the clock is tight for both.
    /// In the last seconds they strike harder and harder, so a seal that is nearly broken gives way.
    mutating func strikeSeal(_ damage: Double) {
        typealias Config = GameConfig.Ritual
        let share = min(Config.mostShare, max(Config.leastShare, (Config.fair / Double(max(1, count))).squareRoot()))
        let push = 1 + (Config.lastPush - 1) * min(1, max(0, 1 - timeLeft / Config.late))
        shrine.hp -= damage * share * push
    }

    private mutating func sendWave() {
        let size = Double(stage.wave + waves / 3) * hard.squareRoot()
        for index in 0..<Int((size + 0.5).rounded(.down)) {
            let side = index % 2 == 0 ? -1.0 : 1.0
            let impX = side * (60 + random.next() * 70)
            let impY = sealY + random.next() * 40
            addEnemy(.imp, x: impX, y: impY, isAwake: true)
        }
    }

    /// Every third of the seal that breaks throws back the shadows, frees sparks and silences the shrine for a moment.
    private mutating func crackSeal() {
        typealias Config = GameConfig.Ritual
        let broken = 1 - shrine.hp / shrine.maxHP
        guard cracks < Config.cracks - 1, broken * Double(Config.cracks) >= Double(cracks + 1) else { return }
        cracks += 1
        castIn = max(castIn, Config.pause)
        blasts.removeAll { $0.caster == 0 }
        for index in enemies.indices where enemies[index].kind == .imp && abs(enemies[index].y - sealY) < Config.burst {
            enemies[index].hp = 0
        }
        dropSouls(Config.souls, x: x, y: sealY - 30)
        events.append(.crack(y: sealY))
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
