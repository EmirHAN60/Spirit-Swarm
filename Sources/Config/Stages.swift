import Foundation

/// One thing on the path. `at` is its distance from the start.
enum PathItem {
    case gate(at: Double, left: Form, right: Form)
    case imps(at: Double, count: Int, x: Double)
    case brutes(at: Double, xs: [Double])
    case hexers(at: Double, xs: [Double])
    case wall(at: Double, hp: Double)
    case cords(at: Double, count: Int)
}

/// A path with the shrine at its end. `STAGES` in Web/src/rules.js holds the same ones.
struct Stage {
    /// From 1 without an end. `place` repeats from 1 to 5.
    var number: Int
    let place: Int
    let length: Double
    let shrineHP: Double
    /// Imps in each wave of the ritual.
    let wave: Int
    let ritual: [Form]
    let items: [PathItem]
    /// Multiplies foes and their strength after the last shrine.
    var corruption = 1.0

    /// How often the whole path was already walked.
    static func cycle(_ number: Int) -> Int { (number - 1) / all.count }

    static func numbered(_ number: Int) -> Stage {
        var stage = all[(number - 1) % all.count]
        stage.number = number
        stage.corruption = 1 + GameConfig.growth * Double(cycle(number))
        return stage
    }

    static let all: [Stage] = [
        Stage(
            number: 1, place: 1, length: 2500, shrineHP: 260, wave: 3, ritual: [.fire, .air, .earth],
            items: [
                .imps(at: 260, count: 6, x: 0),
                .gate(at: 520, left: .air, right: .fire),
                .imps(at: 760, count: 8, x: -50),
                .imps(at: 900, count: 8, x: 60),
                .cords(at: 1130, count: 3),
                .gate(at: 1390, left: .fire, right: .earth),
                .wall(at: 1640, hp: 90),
                .imps(at: 1690, count: 7, x: 0),
                .imps(at: 1960, count: 10, x: 30),
                .brutes(at: 2180, xs: [-30])
            ]
        ),
        Stage(
            number: 2, place: 2, length: 2900, shrineHP: 400, wave: 4, ritual: [.earth, .fire, .lightning],
            items: [
                .imps(at: 260, count: 9, x: 0),
                .gate(at: 500, left: .earth, right: .lightning),
                .imps(at: 760, count: 14, x: 0),
                .brutes(at: 1000, xs: [-65, 65]),
                .gate(at: 1240, left: .fire, right: .air),
                .cords(at: 1450, count: 4),
                .wall(at: 1700, hp: 150),
                .hexers(at: 1800, xs: [-80, 80]),
                .gate(at: 2040, left: .earth, right: .lightning),
                .imps(at: 2290, count: 16, x: -20),
                .brutes(at: 2550, xs: [0])
            ]
        ),
        Stage(
            number: 3, place: 3, length: 3200, shrineHP: 550, wave: 4, ritual: [.lightning, .air, .fire],
            items: [
                .imps(at: 250, count: 12, x: 0),
                .gate(at: 480, left: .fire, right: .air),
                .hexers(at: 720, xs: [-90, 0, 90]),
                .cords(at: 940, count: 4),
                .gate(at: 1200, left: .lightning, right: .fire),
                .imps(at: 1450, count: 22, x: 0),
                .wall(at: 1700, hp: 200),
                .imps(at: 1760, count: 10, x: 0),
                .gate(at: 1990, left: .air, right: .earth),
                .brutes(at: 2230, xs: [-70, 70]),
                .hexers(at: 2330, xs: [0]),
                .cords(at: 2580, count: 5),
                .imps(at: 2830, count: 16, x: 40)
            ]
        ),
        Stage(
            number: 4, place: 4, length: 3500, shrineHP: 600, wave: 4, ritual: [.air, .earth, .lightning],
            items: [
                .imps(at: 250, count: 14, x: -30),
                .gate(at: 470, left: .lightning, right: .earth),
                .brutes(at: 700, xs: [0]),
                .imps(at: 780, count: 14, x: 0),
                .cords(at: 1040, count: 5),
                .gate(at: 1290, left: .earth, right: .fire),
                .wall(at: 1530, hp: 230),
                .hexers(at: 1630, xs: [-85, 85]),
                .imps(at: 1840, count: 20, x: 0),
                .gate(at: 2070, left: .air, right: .lightning),
                .hexers(at: 2300, xs: [-90, 0, 90]),
                .imps(at: 2420, count: 16, x: 0),
                .gate(at: 2660, left: .fire, right: .earth),
                .brutes(at: 2890, xs: [-75, 75]),
                .wall(at: 3120, hp: 200)
            ]
        ),
        Stage(
            number: 5, place: 5, length: 3900, shrineHP: 720, wave: 4, ritual: [.fire, .lightning, .earth],
            items: [
                .imps(at: 250, count: 16, x: 0),
                .gate(at: 460, left: .air, right: .earth),
                .cords(at: 700, count: 5),
                .brutes(at: 950, xs: [-60, 60]),
                .gate(at: 1190, left: .fire, right: .lightning),
                .wall(at: 1430, hp: 240),
                .imps(at: 1500, count: 18, x: 0),
                .hexers(at: 1740, xs: [-90, 0, 90]),
                .gate(at: 1960, left: .earth, right: .air),
                .brutes(at: 2200, xs: [-80, 0, 80]),
                .cords(at: 2470, count: 6),
                .gate(at: 2740, left: .lightning, right: .fire),
                .imps(at: 2980, count: 26, x: 0),
                .wall(at: 3220, hp: 260),
                .hexers(at: 3310, xs: [-80, 80]),
                .brutes(at: 3540, xs: [0])
            ]
        )
    ]
}
