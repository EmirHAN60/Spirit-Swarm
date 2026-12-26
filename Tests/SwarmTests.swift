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
        swarm.gates = [Gate(y: 50, left: .air, right: .fire), Gate(y: 100, left: .earth, right: .fire), Gate(y: 190, left: .earth, right: .air)]
        swarm.advance(dx: 70, isHeld: false)
        run(&swarm, seconds: 0.7)
        XCTAssertEqual(swarm.form, .fire)
        XCTAssertEqual(swarm.level, 1)
        run(&swarm, seconds: 0.5)
        XCTAssertEqual(swarm.level, 2, "Fire again")
        swarm.advance(dx: -140, isHeld: false)
        run(&swarm, seconds: 0.5)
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
        XCTAssertEqual(swarm.phase, .won)
        XCTAssertEqual(cracks, 2)
        XCTAssertEqual(swarm.sealBroken, 1)
        XCTAssertGreaterThan(swarm.timeLeft, 0)
        XCTAssertGreaterThanOrEqual(swarm.stars, 1)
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
        XCTAssertEqual(Double(steps) * GameConfig.step, GameConfig.Ritual.seconds, accuracy: 0.1)
        XCTAssertTrue(swarm.events.contains { if case .late = $0 { true } else { false } })
        let count = swarm.count
        swarm.revive()
        XCTAssertEqual(swarm.phase, .ritual)
        XCTAssertEqual(swarm.timeLeft, GameConfig.Ritual.more)
        XCTAssertEqual(swarm.count, count + GameConfig.Swarm.revive)
    }

    /// The seal breaks and the clock ends in the same step: that is a victory.
    func testTheLastBlowCounts() {
        var swarm = swarmAtTheShrine()
        swarm.shrine.hp = 0
        swarm.timeLeft = GameConfig.step / 2
        swarm.advance(dx: 0, isHeld: false)
        XCTAssertEqual(swarm.phase, .won)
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

    /// Nothing is left on the path, so nobody walks through an empty stretch.
    func testTheSwarmHurriesToTheShrine() {
        var swarm = emptySwarm()
        let before = swarm.y
        run(&swarm, seconds: 1)
        XCTAssertEqual(swarm.y - before, GameConfig.Ritual.charge, accuracy: 1)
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

    // MARK: The end of a run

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

    func testHitsAreAddedUpToOneNumber() {
        var swarm = Swarm(number: 1), watch = HitWatch()
        XCTAssertTrue(watch.look(at: swarm, dt: 1.0 / 60).isEmpty)
        swarm.walls[0].hp -= 4
        let numbers = watch.look(at: swarm, dt: 1.0 / 60)
        XCTAssertEqual(numbers.map(\.amount), [4])
        XCTAssertGreaterThan(watch.glow(HitWatch.wall(0)), 0.5)
        swarm.walls[0].hp -= 3
        XCTAssertTrue(watch.look(at: swarm, dt: 1.0 / 60).isEmpty, "The next number waits a moment")
        XCTAssertEqual(watch.look(at: swarm, dt: 0.4).map(\.amount), [3])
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
}
