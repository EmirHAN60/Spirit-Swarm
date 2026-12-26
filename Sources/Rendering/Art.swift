import SpriteKit

/// The pictures in Resources/Assets.xcassets/Game.spriteatlas. They are drawn in Web/src/art.js and saved by Tools/export-art.js.
/// All of them share one atlas, so SpriteKit can draw the whole crowd in a few passes.
@MainActor
final class Art {
    private let atlas = SKTextureAtlas(named: "Game")
    private var textures: [String: SKTexture] = [:]
    /// The bridge, the mountains and the moon are too large for the atlas.
    private let bridge = SKTexture(imageNamed: "bridge")
    private var strips: [Int: SKTexture] = [:]

    /// The first frames do not wait for the pictures.
    init() { atlas.preload {} }

    func texture(_ name: String) -> SKTexture {
        if let texture = textures[name] { return texture }
        let texture = atlas.textureNamed(name)
        textures[name] = texture
        return texture
    }

    /// A strip of the bridge that starts at `place` units, from 0 up to 256, and is `length` units long.
    func bridgeStrip(at place: Int, length: Int) -> SKTexture {
        let key = place * 100 + length
        if let strip = strips[key] { return strip }
        let rect = CGRect(x: 0, y: CGFloat(place) / 256, width: 1, height: CGFloat(length) / 256)
        let strip = SKTexture(rect: rect, in: bridge)
        strips[key] = strip
        return strip
    }

    /// How high above the lower edge the feet are, as part of the height.
    static func foot(_ name: String) -> CGFloat {
        // White shapes stand exactly where the pictures do that they light up.
        let name = name.hasPrefix("white-") ? String(name.dropFirst(6)) : name
        switch name {
        case "imp", "shrine", "shrinebroken": return 0.14
        case "wall0", "wall1", "wall2", "wallbroken": return 0.25
        case "shield": return 0.38
        case "pine", "cherry", "post": return 0.05
        case "hexer": return 0.08
        case "brute", "flame": return 0.1
        default:
            if name.hasPrefix("gate-") { return 0.08 }
            if name.hasPrefix("obelisk-") { return 0.1 }
            return name.hasPrefix("spirit-") ? 0.24 : 0.5
        }
    }

    /// A picture of a few colors from top to bottom.
    static func gradient(_ colors: [UIColor], stops: [CGFloat]) -> SKTexture {
        let size = CGSize(width: 2, height: 256)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            let parts = colors.map(\.cgColor) as CFArray
            guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: parts, locations: stops) else { return }
            context.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
        }
        return SKTexture(image: image)
    }
}
