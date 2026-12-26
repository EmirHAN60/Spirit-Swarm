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
        for _ in 0..<Int(seconds * 60) { swarm.advance(dx: 0, dy: 0, isHeld: isHeld) }
    }

    // MARK: Elemental forms

    func testAGateGivesTheFormOfItsSideAndTheSameFormGrows() {
        var swarm = emptySwarm()
        swarm.gates = [Gate(y: 50, left: .air, right: .fire), Gate(y: 100, left: .earth, right: .fire), Gate(y: 150, left: .earth, right: .air)]
        swarm.advance(dx: 70, dy: 0, isHeld: false)
        run(&swarm, seconds: 0.7)
        XCTAssertEqual(swarm.form, .fire)
        XCTAssertEqual(swarm.level, 1)
        run(&swarm, seconds: 0.5)
        XCTAssertEqual(swarm.level, 2, "Fire again")
        swarm.advance(dx: -140, dy: 0, isHeld: false)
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
            while swarm.walls[0].hp > 0, swarm.time < 60 { swarm.advance(dx: 0, dy: 0, isHeld: false) }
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

    func testTheShrineOpensAfterThreeObelisks() {
        var swarm = emptySwarm()
        swarm.y = swarm.arena - 1
        run(&swarm, seconds: 0.2)
        XCTAssertEqual(swarm.phase, .ritual)
        let hp = swarm.shrine.hp
        for index in swarm.obelisks.indices {
            XCTAssertFalse(swarm.isShrineOpen)
            XCTAssertEqual(swarm.shrine.hp, hp, "The shield holds")
            swarm.obelisks[index].charge = GameConfig.Ritual.need - 0.01
            swarm.x = swarm.obelisks[index].x
            swarm.targetX = swarm.x
            swarm.y = swarm.obelisks[index].y
            swarm.targetY = swarm.y
            swarm.calm = 9
            swarm.advance(dx: 0, dy: 0, isHeld: true)
            XCTAssertTrue(swarm.obelisks[index].isLit)
        }
        XCTAssertTrue(swarm.isShrineOpen)
        for _ in 0..<3600 where swarm.phase == .ritual {
            swarm.calm = 9
            swarm.advance(dx: 0, dy: 5, isHeld: false)
        }
        XCTAssertEqual(swarm.phase, .won)
        XCTAssertGreaterThanOrEqual(swarm.stars, 1)
    }

    // MARK: The end of a run

    func testASecondChanceComesOnce() {
        var swarm = emptySwarm()
        swarm.spirits = []
        swarm.advance(dx: 0, dy: 0, isHeld: false)
        XCTAssertEqual(swarm.phase, .lost)
        swarm.revive()
        XCTAssertEqual(swarm.phase, .path)
        XCTAssertEqual(swarm.count, GameConfig.Swarm.revive)
        swarm.spirits = []
        swarm.advance(dx: 0, dy: 0, isHeld: false)
        swarm.revive()
        XCTAssertEqual(swarm.phase, .lost)
    }

    func testStagesGoOnWithMoreCorruption() {
        XCTAssertEqual(Stage.numbered(6).place, 1)
        XCTAssertEqual(Stage.numbered(6).number, 6)
        XCTAssertGreaterThan(Stage.numbered(11).corruption, Stage.numbered(6).corruption)
        XCTAssertEqual(Stage.numbered(5).corruption, 1)
        for stage in Stage.all { XCTAssertEqual(stage.ritual.count, GameConfig.Ritual.spots.count) }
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
            swarm.advance(dx: 0, dy: 0, isHeld: false)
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
        var effects = Effects()
        effects.note([.wall(y: 0)], form: .fire)
        XCTAssertGreaterThan(effects.pause, 0)
        effects.wait(0.1)
        XCTAssertEqual(effects.pause, 0)
        effects.note([.wall(y: 0)], form: .fire)
        XCTAssertEqual(effects.pause, 0, "Not twice in a row")
        for _ in 0..<200 { effects.note([.blast(x: 0, y: 0, radius: 50)], form: nil) }
        XCTAssertLessThanOrEqual(effects.flashes.count, 130)
    }
}
