import UIKit

/// The colors of the game. `TINT` in Web/src/art.js and the page's styles hold the same ones.
enum Theme {
    static let night = UIColor(hex: 0x0B1220)
    static let panel = UIColor(hex: 0x16243B)
    static let edge = UIColor(hex: 0x38557A)
    static let button = UIColor(hex: 0x22385A)
    static let cream = UIColor(hex: 0xF4EFD9)
    static let soft = UIColor(hex: 0xB7C7D2)
    static let main = UIColor(hex: 0xFFBB3D)
    static let mainText = UIColor(hex: 0x2B1A04)
    static let essence = UIColor(hex: 0x8DF0DC)
    static let essenceButton = UIColor(hex: 0x1D6B62)
    static let gems = UIColor(hex: 0xFF9EC7)
    static let gemsButton = UIColor(hex: 0x8C2F5D)
    /// Everything that belongs to the corruption.
    static let lime = UIColor(hex: 0xC3F53F)
    static let soul = UIColor(hex: 0xFFF3B8)
    static let bolt = UIColor(hex: 0xE2D2FF)

    static let groundColors = [UIColor(hex: 0x1D2C4A), UIColor(hex: 0x173A42), UIColor(hex: 0x123530)]
    static let mistColors = [UIColor(hex: 0x24345C), UIColor(hex: 0x27406A).withAlphaComponent(0.69), UIColor(hex: 0x27406A).withAlphaComponent(0)]

    static func tint(_ form: Form?) -> UIColor {
        switch form {
        case .air: UIColor(hex: 0x6FE4FF)
        case .fire: UIColor(hex: 0xFF6250)
        case .earth: UIColor(hex: 0xFFBB3D)
        case .lightning: UIColor(hex: 0xB592FF)
        case nil: UIColor(hex: 0xF4EFD9)
        }
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: 1
        )
    }
}
