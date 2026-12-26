import SpriteKit

/// The pictures in Resources/Assets.xcassets/Game.spriteatlas. They are drawn in Web/src/art.js and saved by Tools/export-art.js.
/// All of them share one atlas, so SpriteKit can draw the whole crowd in a few passes.
@MainActor
final class Art {
    private let atlas = SKTextureAtlas(named: "Game")
    private var textures: [String: SKTexture] = [:]
    /// The stones of the bridge floor, the mountains and the moon are too large for the atlas.
    private let bridge: SKTexture = {
        let texture = SKTexture(imageNamed: "bridge")
        // Smaller copies for the far end, so the stones do not flicker while they scroll. This needs a side of 256, 512, 1024...
        texture.usesMipmaps = true
        return texture
    }()
    private var strips: [Int: SKTexture] = [:]

    /// The first frames do not wait for the pictures.
    init() {
        atlas.preload {}
        bridge.preload {}
    }

    func texture(_ name: String) -> SKTexture {
        if let texture = textures[name] { return texture }
        let texture = atlas.textureNamed(name)
        textures[name] = texture
        return texture
    }

    /// How much of the path one picture of the stones covers, about as long as it is wide. The longest strip fits in 11 times.
    static let stones = 352

    /// The part of the stones that lies at `y` on the path and is `length` units long. The picture repeats without a seam.
    func bridgeStrip(at y: Int, length: Int) -> SKTexture {
        let place = ((y % Self.stones) + Self.stones) % Self.stones, key = place * 100 + length
        if let strip = strips[key] { return strip }
        let rect = CGRect(x: 0, y: CGFloat(place) / CGFloat(Self.stones), width: 1, height: CGFloat(length) / CGFloat(Self.stones))
        let strip = SKTexture(rect: rect, in: bridge)
        strips[key] = strip
        return strip
    }

    /// How high above the lower edge the feet are, as part of the height.
    static func foot(_ name: String) -> CGFloat {
        // White shapes stand exactly where the pictures do that they light up.
        let name = name.hasPrefix("white-") ? String(name.dropFirst(6)) : name
        switch name {
        case "imp", "impcrooked": return 0.16
        case "shrine", "shrinefree": return 0.14
        case "wall0", "wall1", "wall2", "wallbroken": return 0.25
        case "pine", "cherry", "post": return 0.05
        case "hexer": return 0.08
        case "brute", "flame": return 0.1
        default:
            if name.hasPrefix("gate-") { return 0.08 }
            if name.hasPrefix("seal") { return 0.06 }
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
