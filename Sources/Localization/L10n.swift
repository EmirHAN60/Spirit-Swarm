import Foundation

/// The words are in Resources/Localizable.xcstrings, made from Web/src/strings.json by Tools/make-strings.py.
enum L10n {
    static func text(_ key: String) -> String { Bundle.main.localizedString(forKey: key, value: nil, table: nil) }

    static func text(_ key: String, _ number: Int) -> String { String(format: text(key), number) }

    static func stageName(_ number: Int) -> String {
        let name = text("stage.\(Stage.numbered(number).place)"), cycle = Stage.cycle(number)
        return cycle == 0 ? name : name + " · " + text("corruption", cycle)
    }

    /// Where and how a run ended.
    static func ending(_ swarm: Swarm) -> String {
        let left = 100 - min(99, Int(swarm.sealBroken * 100))
        if swarm.end == .late { return text("late.how", left) }
        return swarm.y >= swarm.arena ? text("lost.seal", left) : text("lost.path", Int(swarm.way * 100))
    }

    static func reminderPath(to stage: Int) -> String {
        String(format: text("remind.comeback.body"), text("stage.\(Stage.numbered(stage).place)"))
    }
}
