import Foundation

/// The words are in Resources/Localizable.xcstrings, made from Web/src/strings.json by Tools/make-strings.py.
enum L10n {
    static func text(_ key: String) -> String { Bundle.main.localizedString(forKey: key, value: nil, table: nil) }

    static func text(_ key: String, _ number: Int) -> String { String(format: text(key), number) }

    static func stageName(_ number: Int) -> String {
        let name = text("stage.\(Stage.numbered(number).place)"), cycle = Stage.cycle(number)
        return cycle == 0 ? name : name + " · " + text("corruption", cycle)
    }

    static func reminderPath(to stage: Int) -> String {
        String(format: text("remind.comeback.body"), text("stage.\(Stage.numbered(stage).place)"))
    }
}
