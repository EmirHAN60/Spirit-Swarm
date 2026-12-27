import XCTest
@testable import SpiritSwarm

/// Sixteen whole runs from the browser version. The Swift rules must reach the same places at the same times.
/// After any change of rules or numbers: node Tools/record-runs.js
final class RecordedRunTests: XCTestCase {
    private struct Run: Decodable {
        struct Point: Decodable {
            let step: Int
            let phase, form: String
            let count, level, enemies, harvested, lost: Int
            let x, y, energy, shrine, multiplier: Double
            let cycle: Int
        }

        let stage, level: Int
        let points: [Point]
    }

    func testTheRunsOfTheBrowserVersion() throws {
        let file = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "recorded-runs", withExtension: "json"))
        let runs = try JSONDecoder().decode([Run].self, from: Data(contentsOf: file))
        XCTAssertEqual(runs.count, 16)
        for run in runs {
            var swarm = Swarm(number: run.stage, levels: UpgradeLevels(start: run.level, harvest: run.level, link: run.level))
            var step = 0
            for point in run.points {
                while step < point.step {
                    if swarm.phase == .lost { swarm.revive() }
                    let move = Pilot.decide(swarm)
                    swarm.advance(dx: move.dx, isHeld: move.isHeld)
                    step += 1
                }
                let place = "stage \(run.stage), upgrades \(run.level), step \(step)"
                XCTAssertEqual(swarm.phase.rawValue, point.phase, place)
                XCTAssertEqual(swarm.count, point.count, place)
                XCTAssertEqual(swarm.form?.rawValue ?? "", point.form, place)
                XCTAssertEqual(swarm.level, point.level, place)
                XCTAssertEqual(swarm.enemies.count, point.enemies, place)
                XCTAssertEqual(swarm.harvested, point.harvested, place)
                XCTAssertEqual(swarm.lost, point.lost, place)
                XCTAssertEqual(swarm.x, point.x, accuracy: 1e-6, place)
                XCTAssertEqual(swarm.y, point.y, accuracy: 1e-6, place)
                XCTAssertEqual(swarm.energy, point.energy, accuracy: 1e-6, place)
                XCTAssertEqual(swarm.shrine.hp, point.shrine, accuracy: 1e-6, place)
                XCTAssertEqual(swarm.stage.number, point.cycle, place)
                XCTAssertEqual(swarm.multiplier, point.multiplier, place)
                // One wrong step makes everything after it wrong.
                if swarm.count != point.count || swarm.phase.rawValue != point.phase { break }
            }
        }
    }

    /// The rules of a full swarm have to fit many times into one frame.
    func testTheRulesAreFastEnough() {
        var swarm = Swarm(number: 5)
        swarm.grow(200, x: 0, y: 0)
        XCTAssertEqual(swarm.count, GameConfig.Swarm.cap)
        measure {
            for _ in 0..<120 { swarm.advance(dx: 0, isHeld: false) }
        }
    }
}
