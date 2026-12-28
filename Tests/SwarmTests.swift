import SpriteKit
import XCTest
@testable import SpiritSwarm

/// The four mechanics, one by one.
final class SwarmTests: XCTestCase {
    /// An empty path, so that only what a test adds can happen.
    private func emptySwarm() -> Swarm {
        var swarm = Swarm(number: 1)
        swarm.enemies = []
        swarm.gates = []
        swarm.walls = []
        swarm.cords = []
        return swarm
    }

    private func run(_ swarm: inout Swarm, seconds: Double, isHeld: Bool = false) {
        for _ in 0..<Int(seconds * 60) { swarm.advance(dx: 0, isHeld: isHeld) }
    }

    // MARK: Elemental forms

    func testAGateGivesTheFormOfItsSideAndTheSameFormGrows() {
        var swarm = emptySwarm()
        swarm.gates = [Gate(y: 50, left: .air, right: .fire), Gate(y: 110, left: .earth, right: .fire), Gate(y: 400, left: .earth, right: .air)]
        swarm.advance(dx: 70, isHeld: false)
        func pass(_ count: Int) {
            while swarm.gates.filter({ $0.taken != 0 }).count < count, swarm.time < 10 { swarm.advance(dx: 0, isHeld: false) }
        }
        pass(1)
        XCTAssertEqual(swarm.form, .fire)
        XCTAssertEqual(swarm.level, 1)
        pass(2)
        XCTAssertEqual(swarm.level, 2, "Fire again")
        swarm.advance(dx: -140, isHeld: false)
        pass(3)
        XCTAssertEqual(swarm.form, .earth)
        XCTAssertEqual(swarm.level, 1)
        XCTAssertTrue(swarm.spirits.allSatisfy { $0.armor == 1 })
    }

    func testFireBurnsBarricadesFaster() {
        func seconds(_ form: Form?) -> Double {
            var swarm = emptySwarm()
            swarm.form = form
            swarm.level = form == nil ? 0 : 1
            swarm.walls = [Barricade(y: 120, hp: 100, maxHP: 100)]
            while swarm.walls[0].hp > 0, swarm.time < 60 { swarm.advance(dx: 0, isHeld: false) }
            return swarm.time
        }
        XCTAssertLessThan(seconds(.fire), seconds(nil))
        XCTAssertLessThan(seconds(nil), 60)
    }

    func testLightningReachesFoesThatNoSpiritCanTouch() {
        var swarm = emptySwarm()
        swarm.form = .lightning
        swarm.level = 1
        for index in 0..<3 {
            swarm.enemies.append(Enemy(id: 900 + index, kind: .hexer, x: 0, y: 90 + Double(index) * 60, hp: 500, maxHP: 500, wait: 99))
        }
        run(&swarm, seconds: 0.2)
        XCTAssertLessThan(swarm.enemies[2].hp, 500)
    }

    // MARK: One great attack for each form

    /// A swarm that has this form, and still foes that never strike.
    private func fight(as form: Form, foes: [(kind: EnemyKind, x: Double, y: Double)]) -> Swarm {
        var swarm = emptySwarm()
        swarm.form = form
        swarm.level = 1
        for (index, foe) in foes.enumerated() {
            swarm.enemies.append(Enemy(id: 900 + index, kind: foe.kind, x: foe.x, y: foe.y, hp: 500, maxHP: 500, wait: 99, isAwake: true))
        }
        return swarm
    }

    func testAWindBladeCutsEveryFoeInItsWayOnce() {
        var swarm = fight(as: .air, foes: [(.hexer, 0, 170), (.hexer, 0, 230), (.hexer, 0, 290), (.hexer, 140, 230)])
        swarm.advance(dx: 0, isHeld: false)
        let power = swarm.gusts[0].power
        for _ in 0..<40 { swarm.advance(dx: 0, isHeld: false) }
        XCTAssertLessThan(swarm.enemies[0].hp, 500 - power, "The spirits reach this one too")
        for index in 1..<3 { XCTAssertEqual(swarm.enemies[index].hp, 500 - power, accuracy: 1e-9) }
        XCTAssertEqual(swarm.enemies[3].hp, 500, "Beside its way")
    }

    func testAnEmberBurstsAmongFoesAndTheGroundBurnsOn() {
        var swarm = fight(as: .fire, foes: [(.hexer, 0, 200), (.hexer, 40, 210), (.hexer, 0, 330)])
        run(&swarm, seconds: 0.4)
        XCTAssertEqual(swarm.enemies[0].hp, 500, "Still in the air")
        run(&swarm, seconds: 0.1)
        let hit = swarm.enemies[1].hp
        XCTAssertLessThan(hit, 500)
        XCTAssertEqual(swarm.enemies[2].hp, 500, "Too far away")
        run(&swarm, seconds: 0.3)
        XCTAssertLessThan(swarm.enemies[1].hp, hit)
        XCTAssertFalse(swarm.fires.isEmpty)
    }

    func testAStoneWardPushesFoesBreaksSpellsAndRenewsArmor() {
        var swarm = fight(as: .earth, foes: [(.hexer, 40, 60)])
        swarm.cast(x: 0, y: 0, radius: 200, warn: 0.2, by: 900)
        swarm.advance(dx: 0, isHeld: false)
        XCTAssertTrue(swarm.blasts.isEmpty, "The spell is broken")
        XCTAssertGreaterThan(swarm.enemies[0].y, 60)
        XCTAssertEqual(swarm.spirits.filter { $0.armor == 1 }.count, 7, "Every third of twenty")
        XCTAssertLessThan(swarm.enemies[0].hp, 500)
        // Also what the shrine casts.
        swarm.powerIn = 0
        swarm.cast(x: 0, y: swarm.y, radius: 200, warn: 0.2, by: 0)
        swarm.advance(dx: 0, isHeld: false)
        XCTAssertTrue(swarm.blasts.isEmpty)
    }

    func testABoltLeapsFromFoeToFoeAndHoldsThem() {
        var swarm = fight(as: .lightning, foes: [(.imp, 0, 150), (.imp, 60, 210), (.imp, 0, 270), (.imp, 0, 420)])
        swarm.advance(dx: 0, isHeld: false)
        let places = swarm.enemies.map(\.y)
        XCTAssertLessThan(swarm.enemies[0].hp, swarm.enemies[1].hp, "Every leap is weaker")
        XCTAssertLessThan(swarm.enemies[2].hp, 500)
        XCTAssertEqual(swarm.enemies[3].hp, 500, "Out of reach")
        run(&swarm, seconds: 0.3)
        XCTAssertEqual(swarm.enemies[2].y, places[2], "It stands still")
        XCTAssertLessThan(swarm.enemies[3].y, places[3], "This one walks on")
    }

    // MARK: The answer of each gate

    /// Right after a gate, with foes and planks ahead. Nobody strikes.
    private func swarm(through form: Form, foes: [(x: Double, y: Double)] = [(-40, 150), (40, 240)]) -> Swarm {
        var swarm = emptySwarm()
        swarm.gates = [Gate(y: 0.5, left: form, right: form)]
        swarm.walls = [Barricade(y: 330, hp: 100, maxHP: 100)]
        for (index, foe) in foes.enumerated() {
            swarm.enemies.append(Enemy(id: 900 + index, kind: .hexer, x: foe.x, y: foe.y, hp: 500, maxHP: 500, wait: 99))
        }
        swarm.advance(dx: 0, isHeld: false)
        XCTAssertEqual(swarm.form, form)
        return swarm
    }

    func testAirShootsAheadAndBlowsFoesAside() {
        var air = swarm(through: .air), earth = swarm(through: .earth)
        run(&air, seconds: 0.4)
        run(&earth, seconds: 0.4)
        XCTAssertLessThan(air.enemies[0].x, -45)
        XCTAssertGreaterThan(air.enemies[1].x, 45)
        XCTAssertGreaterThan(air.enemies[1].y, 255)
        XCTAssertGreaterThan(air.y, earth.y * 1.5, "The one flies, the other lands")
    }

    func testFireThrowsThreeEmbersAndOneIsForThePlanks() {
        let fire = swarm(through: .fire)
        XCTAssertEqual(fire.embers.count, 3)
        XCTAssertEqual(fire.embers[1].y, 330)
        XCTAssertGreaterThanOrEqual(swarm(through: .fire, foes: []).embers.count, 3, "Also with nobody there")
    }

    func testEarthCracksPlanksAndThrowsFoesBack() {
        let earth = swarm(through: .earth)
        XCTAssertEqual(earth.walls[0].hp, 100 - GameConfig.answer(.earth).wall)
        XCTAssertGreaterThan(earth.enemies[0].slideY, 0)
        XCTAssertEqual(earth.enemies[0].slideX, 0)
    }

    func testLightningHoldsEverythingAhead() {
        let lightning = swarm(through: .lightning)
        XCTAssertTrue(lightning.enemies.allSatisfy { $0.held > 1 })
        XCTAssertEqual(lightning.embers.count, 0)
    }

    func testTheFirstGateComesWithinTwoSeconds() {
        var swarm = Swarm(number: 1)
        while swarm.form == nil, swarm.time < 5 { swarm.advance(dx: -2, isHeld: false) }
        XCTAssertLessThan(swarm.time, 2)
        XCTAssertEqual(swarm.form, .lightning)
        XCTAssertGreaterThan(swarm.enemies.filter { $0.held > 1 }.count, 4, "It is felt at once")
    }

    func testLightningCracklesOnTheSwarmAndThePlanks() {
        var effects = Effects(), struck = swarm(through: .lightning)
        XCTAssertEqual(effects.crackle, 0)
        effects.note(struck)
        XCTAssertGreaterThan(effects.crackle, 0.9)
        XCTAssertGreaterThanOrEqual(effects.flashes.filter { $0.name == "grid" && $0.y == 330 }.count, 9)
        struck.events = []
        effects.age(1)
        XCTAssertEqual(effects.crackle, 0)
    }

    func testBodiesSquashAtAGateAndComeToRest() {
        var effects = Effects(), swarm = Swarm(number: 1)
        XCTAssertEqual(effects.shape(of: swarm.spirits[0], in: swarm).wide, 1)
        for form in Form.allCases {
            swarm.events = [.shift(form, x: 0, y: 0, added: 3)]
            effects.note(swarm)
            XCTAssertGreaterThan(effects.pause, 0)
            effects.wait(1)
            effects.age(0.2)
            let shape = effects.shape(of: swarm.spirits[0], in: swarm)
            XCTAssertGreaterThan(abs(shape.wide - 1) + abs(shape.high - 1) + shape.lift, 0.02, form.rawValue)
            effects.age(2)
            XCTAssertEqual(effects.shape(of: swarm.spirits[0], in: swarm).high, 1)
        }
    }

    func testArmorTakesTheFirstHit() {
        var swarm = emptySwarm()
        swarm.form = .earth
        swarm.level = 1
        for index in swarm.spirits.indices { swarm.spirits[index].armor = 1 }
        swarm.cast(x: 0, y: 0, radius: 200, warn: 0.1, by: 0)
        run(&swarm, seconds: 0.3)
        XCTAssertEqual(swarm.lost, 0)
        swarm.cast(x: 0, y: swarm.y, radius: 200, warn: 0.1, by: 0)
        run(&swarm, seconds: 0.3)
        XCTAssertGreaterThan(swarm.lost, 0)
        XCTAssertLessThanOrEqual(swarm.lost, GameConfig.Blast.most)
    }

    // MARK: Soul Harvest

    func testFallenFoesBecomeNewSpiritsInTheFight() {
        var swarm = emptySwarm()
        let before = swarm.count
        swarm.enemies = [Enemy(id: 900, kind: .brute, x: 0, y: 60, hp: 1, maxHP: 46, wait: 99)]
        run(&swarm, seconds: 2)
        XCTAssertTrue(swarm.enemies.isEmpty)
        XCTAssertEqual(swarm.harvested, GameConfig.foe(.brute).souls)
        XCTAssertGreaterThan(swarm.count, before)
    }

    func testASpreadSwarmCatchesMore() {
        func caught(isHeld: Bool) -> Int {
            var swarm = emptySwarm()
            run(&swarm, seconds: 0.5, isHeld: isHeld)
            swarm.souls = [Soul(id: 900, x: 130, y: swarm.y + 20)]
            run(&swarm, seconds: 1.5, isHeld: isHeld)
            return swarm.harvested
        }
        XCTAssertEqual(caught(isHeld: false), 1)
        XCTAssertEqual(caught(isHeld: true), 0)
    }

    // MARK: Spirit Link

    func testOnlyAGatheredSwarmCutsRoots() {
        var held = emptySwarm(), loose = emptySwarm()
        held.cords = [Cord(y: 150, bite: 5)]
        loose.cords = held.cords
        run(&held, seconds: 2, isHeld: true)
        run(&loose, seconds: 2)
        XCTAssertTrue(held.cords[0].isCut)
        XCTAssertEqual(held.lost, 0)
        XCTAssertTrue(loose.cords[0].isCut)
        XCTAssertEqual(loose.lost, 5)
    }

    func testTheLinkNeedsEnoughSpiritsAndRunsOut() {
        var swarm = emptySwarm()
        swarm.enemies = [Enemy(id: 900, kind: .brute, x: 0, y: 110, hp: 1e6, maxHP: 1e6, wait: 1e6)]
        run(&swarm, seconds: 1, isHeld: true)
        XCTAssertTrue(swarm.isLinked)
        run(&swarm, seconds: 4, isHeld: true)
        XCTAssertLessThan(swarm.energy, GameConfig.Link.ignite + 0.1)

        var few = emptySwarm()
        few.spirits.removeLast(few.count - GameConfig.Link.least + 1)
        few.cords = [Cord(y: 100, bite: 99)]
        run(&few, seconds: 0.5, isHeld: true)
        XCTAssertFalse(few.isLinked)
    }

    // MARK: Ritual Assault

    /// A swarm right before the last charge.
    private func swarmAtTheShrine() -> Swarm {
        var swarm = emptySwarm()
        swarm.y = swarm.arena - 1
        swarm.advance(dx: 0, isHeld: false)
        XCTAssertEqual(swarm.phase, .ritual)
        return swarm
    }

    func testTheChargeCracksTheSealTwiceAndThenBreaksIt() {
        var swarm = swarmAtTheShrine()
        swarm.grow(60, x: swarm.x, y: swarm.y)
        var cracks = 0, before = swarm.y
        for _ in 0..<1500 where swarm.phase == .ritual {
            swarm.calm = 9
            swarm.advance(dx: 0, isHeld: false)
            for case .crack in swarm.events { cracks += 1 }
            XCTAssertGreaterThanOrEqual(swarm.y, before, "It never turns back")
            XCTAssertLessThan(swarm.y, swarm.sealY)
            before = swarm.y
        }
        XCTAssertEqual(swarm.phase, .burst)
        XCTAssertEqual(cracks, 2)
        XCTAssertEqual(swarm.broken.count, 1)
        XCTAssertGreaterThanOrEqual(swarm.broken[0].stars, 1)
    }

    // MARK: Endless cycles

    func testABrokenSealLeadsToTheNextPathWithoutAStop() {
        var swarm = swarmAtTheShrine()
        let shrineY = swarm.shrine.y, count = swarm.count
        swarm.enemies = [Enemy(id: 900, kind: .brute, x: 0, y: swarm.sealY, hp: 500, maxHP: 500, wait: 0)]
        swarm.shrine.hp = 0
        swarm.advance(dx: 0, isHeld: false)
        XCTAssertEqual(swarm.phase, .burst)
        XCTAssertEqual(swarm.stage.number, 2)
        XCTAssertEqual(swarm.multiplier, 1.5)
        XCTAssertFalse(swarm.enemies.contains { $0.id == 900 }, "The old foes are gone")
        XCTAssertEqual(swarm.gates.count, 3, "The next gates are there at once")
        XCTAssertGreaterThan(swarm.count, count)
        var steps = 0
        while swarm.phase == .burst, steps < 200 {
            let before = swarm.y
            swarm.advance(dx: 0, isHeld: false)
            XCTAssertGreaterThan(swarm.y, before)
            steps += 1
        }
        XCTAssertEqual(Double(steps) * GameConfig.step, GameConfig.Cycle.burst, accuracy: 0.05)
        XCTAssertEqual(swarm.phase, .path)
        XCTAssertNil(swarm.passed)
        XCTAssertGreaterThan(swarm.y, shrineY)
        XCTAssertEqual(swarm.y, swarm.origin, accuracy: 5)
        XCTAssertEqual(swarm.lost, 0)
        while swarm.gates[0].taken == 0, swarm.time < 60 { swarm.advance(dx: 0, isHeld: false) }
        XCTAssertGreaterThan(swarm.heat, 0)
    }

    func testEveryCycleIsHarder() {
        var swarm = Swarm(number: 1), last = swarm
        for index in 1...12 {
            swarm.enemies = []
            swarm.breakSeal()
            XCTAssertEqual(swarm.heat, index + index / 5)
            XCTAssertGreaterThan(swarm.hard, last.hard)
            XCTAssertGreaterThanOrEqual(swarm.pace, last.pace)
            XCTAssertLessThanOrEqual(swarm.timeLeft, last.timeLeft)
            XCTAssertGreaterThanOrEqual(swarm.timeLeft, GameConfig.Cycle.leastSeconds)
            XCTAssertGreaterThanOrEqual(swarm.multiplier, last.multiplier)
            XCTAssertGreaterThan(swarm.soulsPerSpirit, last.soulsPerSpirit)
            for (place, gate) in swarm.gates.enumerated() {
                XCTAssertNotEqual(gate.left, gate.right)
                XCTAssertEqual(gate.risk != 0, place % 2 == 1)
            }
            last = swarm
        }
        XCTAssertEqual(swarm.multiplier, GameConfig.Cycle.mostMultiplier)
        XCTAssertLessThanOrEqual(swarm.pace, GameConfig.Cycle.mostPace)
    }

    func testARiskyGateTakesSpiritsAndGivesOneLevelMore() {
        var risky = emptySwarm()
        risky.gates = [Gate(y: 0.5, left: .fire, right: .fire, risk: 1)]
        risky.advance(dx: 0, isHeld: false)
        XCTAssertEqual(risky.lost, 4)
        XCTAssertEqual(risky.level, 2)
        var safe = emptySwarm()
        safe.gates = [Gate(y: 0.5, left: .fire, right: .fire, risk: -1)]
        safe.advance(dx: 0, isHeld: false)
        XCTAssertEqual(safe.lost, 0)
        XCTAssertEqual(safe.level, 1)
    }

    func testTheLastChargeAlwaysEndsWithItsClock() {
        var swarm = swarmAtTheShrine()
        swarm.shrine.hp = 1e9
        var steps = 0
        while swarm.phase == .ritual, steps < 3000 {
            swarm.calm = 9
            swarm.advance(dx: 0, isHeld: false)
            steps += 1
        }
        XCTAssertEqual(swarm.phase, .lost)
        XCTAssertGreaterThan(swarm.count, 0, "Lost by time, not by strength")
        XCTAssertEqual(swarm.end, .late)
        XCTAssertEqual(Double(steps) * GameConfig.step, GameConfig.Ritual.seconds, accuracy: 0.1)
        XCTAssertTrue(swarm.events.contains { if case .late = $0 { true } else { false } })
        let count = swarm.count
        swarm.revive()
        XCTAssertEqual(swarm.phase, .ritual)
        XCTAssertEqual(swarm.timeLeft, GameConfig.Ritual.more)
        XCTAssertEqual(swarm.count, count + GameConfig.Swarm.revive)
    }

    func testTheEndHasItsReason() {
        var swarm = emptySwarm()
        XCTAssertNil(swarm.end)
        swarm.spirits = []
        swarm.advance(dx: 0, isHeld: false)
        XCTAssertEqual(swarm.end, .lost)
        XCTAssertTrue(L10n.ending(swarm).contains("0%") || L10n.ending(swarm).contains("%0"), L10n.ending(swarm))
        for key in ["late", "lost", "late.how", "lost.path", "lost.seal"] { XCTAssertNotEqual(L10n.text(key), key) }
    }

    /// Each spirit of a small swarm counts more at the seal, and all of them more in the last seconds.
    func testTheSealIsFairToEverySize() {
        func damage(_ count: Int, timeLeft: Double = 20) -> Double {
            var swarm = swarmAtTheShrine()
            swarm.spirits = []
            swarm.grow(count, x: 0, y: swarm.y)
            swarm.timeLeft = timeLeft
            let before = swarm.shrine.hp
            swarm.strikeSeal(10)
            return before - swarm.shrine.hp
        }
        XCTAssertEqual(damage(45), 10, accuracy: 1e-6)
        XCTAssertGreaterThan(damage(12), damage(45))
        XCTAssertLessThan(damage(120), damage(45))
        XCTAssertGreaterThan(damage(120) * 120, damage(45) * 45, "A larger swarm is still faster")
        XCTAssertGreaterThan(damage(45) * 45, damage(12) * 12)
        XCTAssertEqual(damage(45, timeLeft: 8), 10, accuracy: 1e-6)
        XCTAssertEqual(damage(45, timeLeft: 4), 16, accuracy: 1e-6)
        XCTAssertEqual(damage(45, timeLeft: 0), 22, accuracy: 1e-6)
    }

    /// A tiny swarm in front of a barricade gets on after all.
    func testLongWaitsMakeTheSwarmStrikeHarder() {
        var swarm = emptySwarm()
        swarm.walls = [Barricade(y: swarm.y + 60, hp: 1e6, maxHP: 1e6)]
        run(&swarm, seconds: 3)
        let early = swarm.walls[0].hp
        run(&swarm, seconds: 2)
        let first = early - swarm.walls[0].hp
        run(&swarm, seconds: 5)
        let late = swarm.walls[0].hp
        run(&swarm, seconds: 2)
        XCTAssertGreaterThan(late - swarm.walls[0].hp, first * 1.5)
    }

    /// A healthy swarm breaks the seal in time, with every form and also in later cycles.
    func testAHealthySwarmBreaksTheSealInTime() {
        for cycle in [0, 2, 4] {
            for form in Form.allCases {
                var swarm = Swarm(number: 1)
                for _ in 0..<cycle { swarm.breakSeal() }
                swarm.enemies = []
                swarm.gates = []
                swarm.walls = []
                swarm.cords = []
                swarm.spirits = []
                swarm.form = form
                swarm.level = 2
                swarm.phase = .path
                swarm.y = swarm.arena - 1
                swarm.grow(50, x: 0, y: swarm.y)
                var steps = 0
                repeat {
                    let move = Pilot.decide(swarm)
                    swarm.advance(dx: move.dx, isHeld: move.isHeld)
                    steps += 1
                } while swarm.phase != .lost && swarm.phase != .burst && steps < 2000
                XCTAssertEqual(swarm.phase, .burst, "\(form) after \(cycle) seals")
                XCTAssertGreaterThan(steps, 300, "It is no gift either")
            }
        }
    }

    /// Nothing of a lost run is seen or heard in the next one.
    @MainActor
    func testANewRunStartsClean() {
        var swarm = emptySwarm()
        swarm.spirits = []
        swarm.advance(dx: 0, isHeld: false)
        let hud = HUD()
        hud.show(swarm)
        XCTAssertEqual(hud.line, L10n.text("lost"))
        hud.reset()
        XCTAssertNil(hud.line)
        XCTAssertNil(hud.sign)
        var fresh = Swarm(number: 1)
        hud.show(fresh)
        for _ in 0..<60 {
            XCTAssertNil(hud.line)
            XCTAssertFalse(hud.values.isInDanger)
            XCTAssertFalse(hud.isTicking)
            fresh.advance(dx: 0, isHeld: false)
            hud.show(fresh)
        }
    }

    @MainActor
    func testTheLastSecondsWarn() {
        var swarm = swarmAtTheShrine()
        swarm.shrine.hp = 1e9
        let hud = HUD()
        var ticks = 0, alarms = 0
        for _ in 0..<1800 where swarm.phase == .ritual {
            swarm.calm = 9
            swarm.advance(dx: 0, isHeld: false)
            hud.show(swarm)
            if swarm.phase == .ritual, swarm.timeLeft > 8.1 { XCTAssertFalse(hud.values.isInDanger) }
            if hud.isTicking { if hud.values.isLast { alarms += 1 } else { ticks += 1 } }
        }
        XCTAssertEqual(ticks, 5)
        XCTAssertEqual(alarms, 3)
        XCTAssertFalse(hud.values.isInDanger, "The warning ends with the run")
        XCTAssertEqual(hud.line, L10n.text("late"))
    }

    /// The seal breaks and the clock ends in the same step: that is a victory.
    func testTheLastBlowCounts() {
        var swarm = swarmAtTheShrine()
        swarm.shrine.hp = 0
        swarm.timeLeft = GameConfig.step / 2
        swarm.advance(dx: 0, isHeld: false)
        XCTAssertEqual(swarm.phase, .burst)
    }

    func testTheSpiritLinkBurnsTheSeal() {
        var loose = swarmAtTheShrine()
        loose.grow(40, x: 0, y: loose.y)
        var held = loose
        for _ in 0..<240 {
            loose.calm = 9
            held.calm = 9
            loose.advance(dx: 0, isHeld: false)
            held.advance(dx: 0, isHeld: true)
        }
        XCTAssertLessThan(held.shrine.hp, loose.shrine.hp)
    }

    /// The bridge rushes by on the way to a fight, but not through it.
    func testTheWayIsFastAndTheFightIsNot() {
        var swarm = emptySwarm()
        run(&swarm, seconds: 1)
        XCTAssertEqual(swarm.y, GameConfig.Swarm.travel, accuracy: 1)
        swarm.enemies = [Enemy(id: 900, kind: .hexer, x: 0, y: swarm.y + swarm.front + 30, hp: 1e6, maxHP: 1e6, wait: 1e6, isAwake: true)]
        let before = swarm.y
        swarm.advance(dx: 0, isHeld: false)
        XCTAssertEqual((swarm.y - before) / GameConfig.step, GameConfig.Swarm.walk * GameConfig.Swarm.busyWalk, accuracy: 0.01)
        swarm.enemies = []
        swarm.advance(dx: 0, isHeld: false)
        XCTAssertLessThan(swarm.flow, GameConfig.Swarm.walk, "It picks up speed again bit by bit")
        run(&swarm, seconds: 1)
        XCTAssertEqual(swarm.flow, GameConfig.Swarm.travel)
    }

    /// A samurai at the side of the bridge is not passed without a fight either, and all rows strike.
    func testSamuraiHoldTheSwarmForAMoment() {
        var swarm = emptySwarm()
        swarm.enemies = [Enemy(id: 900, kind: .brute, x: 100, y: 200, hp: 1e6, maxHP: 1e6, wait: 1e6)]
        var clashes = 0, still = 0, left = 1e6
        for _ in 0..<360 {
            let before = swarm.y
            swarm.advance(dx: 0, isHeld: false)
            if swarm.y == before { still += 1 }
            for case .clash in swarm.events { clashes += 1 }
            // Later the swarm has passed it, and it is gone.
            left = min(left, swarm.enemies.first?.hp ?? left)
        }
        XCTAssertEqual(clashes, 1, "Only once for each")
        XCTAssertEqual(Double(still) * GameConfig.step, GameConfig.Swarm.hold, accuracy: 0.05)
        XCTAssertLessThan(left, 1e6 - 10)
        // Once the foe has fallen, nothing holds the swarm.
        var short = emptySwarm()
        short.enemies = [Enemy(id: 900, kind: .brute, x: 0, y: 200, hp: 500, maxHP: 500, wait: 1e6)]
        while short.hold <= 0, short.time < 5 { short.advance(dx: 0, isHeld: false) }
        XCTAssertGreaterThan(short.hold, 0)
        short.enemies = []
        short.advance(dx: 0, isHeld: false)
        XCTAssertEqual(short.hold, 0)
    }

    /// Nothing is left on the path, so nobody walks through an empty stretch.
    func testNoPathEndsWithALongWalk() {
        for stage in Stage.all {
            let last = stage.items.map { item in
                switch item {
                case .gate(let at, _, _), .imps(let at, _, _), .brutes(let at, _), .hexers(let at, _), .wall(let at, _), .cords(let at, _): at
                }
            }.max() ?? 0
            XCTAssertLessThanOrEqual(stage.length - last, 210, "Stage \(stage.number)")
        }
    }

    // MARK: Sound

    func testEverySoundIsLoudEnoughAndNeverTooLoud() {
        for sound in Sound.allCases {
            for pitch in sound.pitches {
                let samples = SoundSynth.samples(for: sound, pitch: pitch)
                XCTAssertEqual(Double(samples.map(abs).max() ?? 0), sound.peak, accuracy: 0.001, sound.rawValue)
            }
        }
        XCTAssertEqual(Set(Sound.byWeight).union([.press, .buy]), Set(Sound.allCases))
    }

    /// All eight recordings are in the app, start at once, never clip, and play in every pitch.
    func testTheRecordingsAreInTheAppAndNeverClip() throws {
        let recorded = Sound.allCases.filter { $0.file != nil }
        XCTAssertEqual(Set(recorded.compactMap { $0.file?.name }).count, 8)
        for sound in recorded {
            let file = try XCTUnwrap(sound.file)
            var lengths: [Int] = []
            for turn in sound.pitches.indices {
                let samples = try XCTUnwrap(SoundFile.samples(for: sound, turn: turn), file.name)
                let loudest = samples.map(abs).max() ?? 0
                XCTAssertEqual(Double(loudest), file.peak * Sound.gains[turn], accuracy: 0.03, sound.rawValue)
                let start = samples.firstIndex { abs($0) > loudest * 0.1 } ?? samples.count
                XCTAssertLessThan(Double(start) / SoundSynth.rate, 0.06, "\(sound.rawValue) starts at once")
                lengths.append(samples.count)
            }
            XCTAssertEqual(Set(lengths).count, sound.pitches.count, "Every pitch has its own length")
            XCTAssertLessThan(Double(lengths.max() ?? 0) / SoundSynth.rate, 2.5)
        }
        XCTAssertNil(SoundFile.samples(for: .hit, turn: 0), "The others are computed")
    }

    // MARK: The end of a run

    /// Tools/check-balance.js checks the same with players that make mistakes.
    func testTheFirstCycleStaysFair() {
        for isStill in [true, false] {
            var swarm = Swarm(number: 1), last = swarm.lost, falls: [Int] = [], worst = 0
            var arrived: Int?
            while swarm.broken.isEmpty, !swarm.isOver, swarm.time < 150 {
                let move = isStill ? Pilot.Move(dx: 0, isHeld: false) : Pilot.decide(swarm)
                swarm.advance(dx: move.dx, isHeld: move.isHeld)
                falls = falls.suffix(14) + [swarm.lost - last]
                last = swarm.lost
                worst = max(worst, falls.reduce(0, +))
                if arrived == nil, swarm.phase == .ritual { arrived = swarm.count }
            }
            XCTAssertEqual(swarm.broken.count, 1, "The first seal breaks, even with a still finger: \(isStill)")
            XCTAssertGreaterThanOrEqual(arrived ?? 0, 30)
            XCTAssertLessThanOrEqual(worst, 10, "Spirits lost within a quarter of a second")
        }
    }

    func testNoBlastTakesMostOfASmallSwarm() {
        for (count, most) in [(20, 6), (40, 12), (60, 14)] {
            var swarm = emptySwarm()
            swarm.grow(count - swarm.count, x: 0, y: 0)
            swarm.cast(x: 0, y: 0, radius: 400, warn: 0.1, by: 0)
            run(&swarm, seconds: 0.2)
            XCTAssertEqual(swarm.lost, most)
        }
    }

    func testALaterStartHasMoreSpirits() {
        XCTAssertEqual([1, 2, 5, 6, 12].map { Swarm(number: $0).count }, [20, 26, 44, 50, 50])
    }

    func testASecondChanceComesOnce() {
        var swarm = emptySwarm()
        swarm.spirits = []
        swarm.advance(dx: 0, isHeld: false)
        XCTAssertEqual(swarm.phase, .lost)
        swarm.revive()
        XCTAssertEqual(swarm.phase, .path)
        XCTAssertEqual(swarm.count, GameConfig.Swarm.revive)
        swarm.spirits = []
        swarm.advance(dx: 0, isHeld: false)
        swarm.revive()
        XCTAssertEqual(swarm.phase, .lost)
    }

    func testStagesGoOnWithMoreCorruption() {
        XCTAssertEqual(Stage.numbered(6).place, 1)
        XCTAssertEqual(Stage.numbered(6).number, 6)
        XCTAssertGreaterThan(Stage.numbered(11).corruption, Stage.numbered(6).corruption)
        XCTAssertEqual(Stage.numbered(5).corruption, 1)
    }

    @MainActor
    func testEachHintShowsOnceAndFadesQuickly() {
        var swarm = Swarm(number: 1)
        let hud = HUD()
        var saved: Set<Hint> = []
        hud.onSign = { saved = $0 }
        hud.show(swarm)
        XCTAssertEqual(hud.sign, .start)
        XCTAssertEqual(saved, [.start])
        for _ in 0..<130 {
            swarm.advance(dx: 0, isHeld: false)
            hud.show(swarm)
        }
        XCTAssertNil(hud.sign, "Gone after two seconds")
        hud.show(Swarm(number: 1))
        XCTAssertNil(hud.sign, "The next run does not show it again")
    }

    /// Looks for a time and collects the numbers. `hasRoom` is what the screen answers.
    private func numbers(_ watch: inout HitWatch, _ swarm: Swarm, dt: Double = 1.0 / 60, hasRoom: Bool = true) -> [HitWatch.Number] {
        var all: [HitWatch.Number] = []
        watch.look(at: swarm, dt: dt) {
            if hasRoom { all.append($0) }
            return hasRoom
        }
        return all
    }

    func testHitsAreAddedUpToOneNumber() {
        var swarm = Swarm(number: 1), watch = HitWatch()
        swarm.gates = []
        XCTAssertTrue(numbers(&watch, swarm).isEmpty)
        swarm.walls[0].hp -= 4
        XCTAssertTrue(numbers(&watch, swarm).isEmpty, "Too little to tell")
        XCTAssertGreaterThan(watch.glow(HitWatch.wall(0)), 0.5)
        swarm.walls[0].hp -= 3
        XCTAssertTrue(numbers(&watch, swarm, hasRoom: false).isEmpty)
        XCTAssertEqual(numbers(&watch, swarm).map(\.amount), [7], "Without room it waits and grows")
        swarm.walls[0].hp -= 9
        XCTAssertTrue(numbers(&watch, swarm).isEmpty, "The next number waits a moment")
        XCTAssertEqual(numbers(&watch, swarm, dt: 0.8).map(\.amount), [9])
    }

    func testGatesAndTheSealSilenceTheNumbers() {
        var swarm = Swarm(number: 1), watch = HitWatch()
        swarm.gates = [Gate(y: swarm.y + 150, left: .air, right: .fire)]
        _ = numbers(&watch, swarm)
        swarm.walls[0].hp -= 20
        XCTAssertTrue(numbers(&watch, swarm).isEmpty, "A choice is close")
        var ritual = swarmAtTheShrine(), other = HitWatch()
        _ = numbers(&other, ritual)
        ritual.shrine.hp -= 200
        XCTAssertTrue(numbers(&other, ritual).isEmpty, "The bar tells it")
        XCTAssertGreaterThan(other.glow(HitWatch.seal), 0.5)
    }

    func testWonAndLostSpiritsAreOneNumber() {
        let swarm = emptySwarm()
        var watch = HitWatch()
        watch.note([.born(x: 0, y: 0), .born(x: 0, y: 0), .born(x: 0, y: 0), .fade(x: 0, y: 0)])
        let all = numbers(&watch, swarm)
        XCTAssertEqual(all.map(\.amount), [2])
        XCTAssertEqual(all.first?.kind, .won)
        watch.note([.born(x: 0, y: 0)])
        watch.clear(isAll: false)
        XCTAssertTrue(numbers(&watch, swarm, dt: 2).isEmpty, "Nothing old is told after a gate")
    }

    @MainActor
    func testSmallWordsLeaveRoomAndLargeOnesClearThem() {
        var camera = PathCamera()
        camera.fit(CGSize(width: 390, height: 844), bottom: 34)
        let words = WordPool(parent: SKNode(), level: 0)
        XCTAssertTrue(words.murmur("7", x: 0, y: 0, color: .white, camera: camera))
        XCTAssertFalse(words.murmur("8", x: 5, y: 0, color: .white, camera: camera), "Not over another one")
        XCTAssertTrue(words.murmur("8", x: 100, y: 0, color: .white, camera: camera))
        XCTAssertTrue(words.murmur("9", x: -100, y: 0, color: .white, camera: camera))
        XCTAssertFalse(words.murmur("9", x: 0, y: 200, color: .white, camera: camera), "Three are enough")
        words.say("+5", x: 0, y: 0, color: .white, size: 34)
        XCTAssertEqual(words.shown, 1)
    }

    /// Nothing of the last moment hangs over the next gate, phase or cycle.
    @MainActor
    func testEffectsAreClearedBetweenPhases() {
        let world = WorldNode(art: Art())
        world.fit(CGSize(width: 390, height: 844), bottom: 34)
        var swarm = Swarm(number: 1)
        swarm.events = [.shift(.air, x: 0, y: 0, added: 5)]
        world.note(swarm)
        XCTAssertTrue(world.effects.flashes.contains { $0.age < 0 }, "The later gusts still wait")
        XCTAssertEqual(world.words.shown, 1)
        swarm.events = [.ritual]
        world.note(swarm)
        XCTAssertFalse(world.effects.flashes.contains { $0.age < 0 })
        XCTAssertEqual(world.words.shown, 0)
        swarm.events = [.blast(x: 0, y: 0, radius: 50)]
        world.note(swarm)
        world.linkGlow = 1
        var fresh = Effects()
        swarm.events = [.won(x: 0, y: 100, shrineY: 200)]
        fresh.note(swarm)
        world.note(swarm)
        XCTAssertEqual(world.effects.flashes.count, fresh.flashes.count, "Only what belongs to the break")
        XCTAssertEqual(world.linkGlow, 0)
        XCTAssertEqual(world.words.shown, 1, "The new multiplier")
    }

    func testAHeavyHitHoldsTheGameOnlyForABlink() {
        var effects = Effects(), swarm = Swarm(number: 1)
        swarm.events = [.wall(y: 0)]
        effects.note(swarm)
        XCTAssertGreaterThan(effects.pause, 0)
        effects.wait(0.1)
        XCTAssertEqual(effects.pause, 0)
        effects.note(swarm)
        XCTAssertEqual(effects.pause, 0, "Not twice in a row")
        swarm.events = [.blast(x: 0, y: 0, radius: 50)]
        for _ in 0..<200 { effects.note(swarm) }
        XCTAssertLessThanOrEqual(effects.flashes.count, 130)
    }

    /// The side bridges stay joined to the lane, hide their inner ends under it, and never need more than their twelve sprites.
    @MainActor
    func testTheSideBridgesStayJoinedToTheLane() {
        let bridges = SideBridges()
        XCTAssertEqual(bridges.sprites.joined().count, 12)
        var camera = PathCamera(), shown = 0
        camera.fit(CGSize(width: 390, height: 844), bottom: 34)
        var swarm = Swarm(number: 1)
        for _ in 0..<60 {
            swarm.y += 60
            camera.aim(at: swarm, dt: 1, isNew: true)
            bridges.draw(camera)
            XCTAssertLessThanOrEqual(SideBridges.places(from: camera.y).count, 2)
            for sprite in bridges.sprites.joined() where !sprite.isHidden {
                shown += 1
                XCTAssertLessThanOrEqual(sprite.alpha, 0.9)
                XCTAssertGreaterThan(sprite.frame.width, 0)
                // The end lies under the lane: 170 units wide on each side, narrowing towards the shrine.
                let isLeft = sprite.xScale > 0, inner = isLeft ? sprite.frame.maxX : sprite.frame.minX
                XCTAssertEqual(isLeft, inner < 195)
                XCTAssertEqual(sprite.position.x, inner, accuracy: 0.01)
            }
            for y in SideBridges.places(from: camera.y) {
                for side in [-1.0, 1] {
                    let end = camera.see(side * SideBridges.end, y), edge = camera.see(side * 170, y), middle = camera.see(0, y)
                    XCTAssertLessThan(abs(end.point.x - middle.point.x), abs(edge.point.x - middle.point.x))
                }
            }
        }
        XCTAssertGreaterThan(shown, 100)
    }

    /// The floor, the railing and everything on the bridge share one curve of depth that ends at the shrine.
    func testTheBridgeHasRealPerspective() {
        for size in [CGSize(width: 375, height: 667), CGSize(width: 440, height: 956)] {
            var camera = PathCamera()
            camera.fit(size, bottom: size.height > 700 ? 34 : 0)
            let near = camera.see(0, camera.y), left = camera.see(-164, camera.y), middle = camera.see(0, camera.y + PathCamera.eye)
            XCTAssertEqual(middle.scale, near.scale / 2, accuracy: 0.001)
            // The railing is one straight line towards the shrine.
            var last = near, step = CGFloat.infinity
            for far in stride(from: 100.0, through: camera.end, by: 100) {
                let here = camera.see(0, camera.y + far), side = camera.see(-164, camera.y + far)
                let share = here.scale / near.scale
                XCTAssertEqual(here.point.x - side.point.x, (near.point.x - left.point.x) * share, accuracy: 0.001)
                // The farther away, the smaller and slower.
                XCTAssertLessThan(here.scale, last.scale)
                XCTAssertLessThan(here.point.y - last.point.y, step)
                step = here.point.y - last.point.y
                last = here
            }
            XCTAssertEqual(Double(camera.see(0, camera.y + camera.end).point.y), camera.horizon, accuracy: 0.01)
            // The stones have no gaps, and they lie where the curve puts what stands on them.
            var next: Int?, count = 0, drift = 0.0
            camera.eachStrip { y, length in
                if let next { XCTAssertEqual(y, next) }
                next = y + length
                count += 1
                XCTAssertLessThanOrEqual(((y % Art.stones) + Art.stones) % Art.stones + length, Art.stones)
                let low = camera.see(0, Double(y)).point.y, high = camera.see(0, Double(y + length)).point.y
                drift = max(drift, abs(Double((low + high) / 2 - camera.see(0, Double(y) + Double(length) / 2).point.y)))
            }
            XCTAssertLessThan(drift, 0.15)
            XCTAssertLessThan(count, 160)
        }
    }

    /// A piece of the railing leans towards the shrine, but its upright lines stay upright.
    func testTheRailingLeansButStaysUpright() {
        for (across, up) in [(CGVector(dx: 0.3, dy: 1.1), 1.2), (CGVector(dx: -0.3, dy: 1.1), 1.2), (CGVector(dx: -0.01, dy: 0.2), 0.3)] {
            let slant = Slant(across: across, up: CGFloat(up))
            func move(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                let turnedX = (x * cos(slant.inner) - y * sin(slant.inner)) * slant.wide
                let turnedY = (x * sin(slant.inner) + y * cos(slant.inner)) * slant.high
                return CGPoint(x: turnedX * cos(slant.outer) - turnedY * sin(slant.outer), y: turnedX * sin(slant.outer) + turnedY * cos(slant.outer))
            }
            XCTAssertEqual(move(1, 0).x, across.dx, accuracy: 0.0001)
            XCTAssertEqual(move(1, 0).y, across.dy, accuracy: 0.0001)
            XCTAssertEqual(move(0, 1).x, 0, accuracy: 0.0001)
            XCTAssertEqual(move(0, 1).y, CGFloat(up), accuracy: 0.0001)
        }
    }

    /// Everything that was cut out of EmirHAN's sheets is in the app, at the size that the game expects.
    func testThePaintedSpritesAreInTheApp() {
        let sizes: [String: CGSize] = [
            "beam": CGSize(width: 72, height: 12), "beam-stone": CGSize(width: 72, height: 12), "panel": CGSize(width: 72, height: 46),
            "panel-stone": CGSize(width: 72, height: 46), "panel-broken": CGSize(width: 72, height: 50), "lantern": CGSize(width: 44, height: 80),
            "post": CGSize(width: 22, height: 80), "post-stone": CGSize(width: 38, height: 82), "cord": CGSize(width: 330, height: 74),
            "cordcut": CGSize(width: 330, height: 74), "wall0": CGSize(width: 330, height: 130), "wallbroken": CGSize(width: 330, height: 130),
            "slab": CGSize(width: 46, height: 68), "slab-low": CGSize(width: 46, height: 68), "brute": CGSize(width: 128, height: 132),
            "oni": CGSize(width: 100, height: 140), "hexer": CGSize(width: 62, height: 86), "imp": CGSize(width: 44, height: 56),
            "white-oni": CGSize(width: 100, height: 140), "spirit-group": CGSize(width: 96, height: 96), "spirit-wisp-none": CGSize(width: 48, height: 48),
            "ember": CGSize(width: 104, height: 68), "volley": CGSize(width: 108, height: 72), "crescent": CGSize(width: 120, height: 115),
            "scorch": CGSize(width: 144, height: 127), "chain": CGSize(width: 160, height: 74), "zigzag": CGSize(width: 160, height: 58),
            "grid": CGSize(width: 100, height: 101), "web": CGSize(width: 150, height: 131), "gust": CGSize(width: 180, height: 92),
            "swirl": CGSize(width: 110, height: 97), "vortex": CGSize(width: 96, height: 101), "dart": CGSize(width: 120, height: 54),
            "ward": CGSize(width: 230, height: 202), "orbit": CGSize(width: 130, height: 120), "crystal": CGSize(width: 90, height: 80),
            "dome": CGSize(width: 150, height: 109), "shrine": CGSize(width: 240, height: 218), "shrinefree": CGSize(width: 240, height: 218),
            "seal0": CGSize(width: 330, height: 210), "seal1": CGSize(width: 330, height: 210), "seal2": CGSize(width: 330, height: 210),
            "white-seal2": CGSize(width: 330, height: 210), "sealbroken": CGSize(width: 330, height: 210),
            "sealburst": CGSize(width: 330, height: 279), "shard": CGSize(width: 32, height: 27)
        ]
        for (name, size) in sizes { XCTAssertEqual(UIImage(named: name)?.size, size, name) }
    }

    /// One leader at most in every group of brutes, alone or in the middle.
    func testOnlyOneBruteLeads() {
        for number in 1...Stage.all.count {
            let brutes = Swarm(number: number).enemies.filter { $0.kind == .brute }
            for group in Dictionary(grouping: brutes, by: \.y).values {
                // A pair has no middle, so it has no leader.
                XCTAssertEqual(group.filter(\.isChief).count, group.count == 2 ? 0 : 1, "Stage \(number)")
            }
        }
    }
}
