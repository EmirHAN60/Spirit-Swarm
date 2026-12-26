import Foundation

/// A simple player. It walks behind the main menu and plays the recorded runs of the tests.
/// `Pilot` in Web/src/rules.js decides the same.
enum Pilot {
    struct Move {
        var dx, dy: Double
        var isHeld: Bool
    }

    static func decide(_ swarm: Swarm) -> Move {
        var goalX = 0.0, goalY = swarm.y, isHeld = false
        let gate = swarm.gates.first { $0.taken == 0 }
        if swarm.phase == .path {
            if let gate, gate.y - swarm.y < 260 {
                goalX = worth(swarm, gate.left, from: gate.y) >= worth(swarm, gate.right, from: gate.y) ? -70 : 70
            }
            isHeld = holdsOnPath(swarm)
        } else {
            let dark = swarm.obelisks.filter { !$0.isLit }
            let next = dark.first { $0.form == swarm.form } ?? dark.first
            goalX = next?.x ?? swarm.shrine.x
            goalY = next?.y ?? swarm.shrine.y - 110
            isHeld = swarm.energy > (swarm.isHeld ? 0.1 : 0.8) && closeFoes(swarm, 40, awakeOnly: false) >= 3
        }
        let danger = swarm.blasts.first { $0.left < 0.8 && swarm.isWithin($0.x, $0.y, $0.radius + 25) }
        let isAtGate = gate.map { $0.y - swarm.y < 60 } ?? false
        if let danger, !isAtGate {
            goalX = danger.x > 0 ? danger.x - 95 : danger.x + 95
            isHeld = true
        }
        let most = 5.0
        return Move(
            dx: min(most, max(-most, goalX - swarm.targetX)),
            dy: swarm.phase == .ritual ? min(most, max(-most, goalY - swarm.targetY)) : 0,
            isHeld: isHeld
        )
    }

    private static func holdsOnPath(_ swarm: Swarm) -> Bool {
        let areCordsClose = swarm.cords.contains { !$0.isCut && $0.y - swarm.y > -20 && $0.y - swarm.y < swarm.radius + 130 }
        if areCordsClose { return true }
        guard swarm.energy > (swarm.isHeld ? 0.35 : 0.8), closeFoes(swarm, 45, awakeOnly: true) >= 3 else { return false }
        return !swarm.cords.contains { !$0.isCut && $0.y - swarm.y < 420 && $0.y > swarm.y }
    }

    private static func closeFoes(_ swarm: Swarm, _ margin: Double, awakeOnly: Bool) -> Int {
        let reach = swarm.radius + margin
        return swarm.enemies.filter { ($0.isAwake || !awakeOnly) && swarm.isWithin($0.x, $0.y, reach) }.count
    }

    /// How much a form helps until the next gate.
    private static func worth(_ swarm: Swarm, _ form: Form, from: Double) -> Double {
        let until = swarm.gates.first { $0.y > from }?.y ?? swarm.arena + 1
        var worth = form == swarm.form ? 3.0 : 0
        if form == .air { worth += 4 }
        if form == .fire { worth += 9 * Double(swarm.walls.filter { $0.y > from && $0.y < until }.count) }
        for enemy in swarm.enemies where enemy.y > from && enemy.y < until {
            switch (enemy.kind, form) {
            case (.imp, .lightning): worth += 0.6
            case (.imp, .fire): worth += 0.45
            case (.brute, .earth): worth += 6
            case (.hexer, .air): worth += 2
            default: break
            }
        }
        return worth
    }
}
