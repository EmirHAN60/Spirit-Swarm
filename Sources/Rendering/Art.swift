import SpriteKit

/// The pictures in Resources/Assets.xcassets/Game.spriteatlas. Most are drawn in Web/src/art.js and saved by Tools/export-art.js.
/// The gates and what Tools/cut-sprites.py and Tools/cut-effects.py cut out of EmirHAN's sheets are painted.
/// All of them share one atlas, so SpriteKit can draw the whole crowd in a few passes.
@MainActor
final class Art {
    private let atlas = SKTextureAtlas(named: "Game")
    private var textures: [String: SKTexture] = [:]
    /// The stones of the bridge floor and the layers of the backdrop are too large for the atlas.
    /// Smaller copies of the stones are for the far end, so they do not flicker while they scroll.
    private let floors: [SKTexture] = {
        guard let image = UIImage(named: "bridge") else { return [SKTexture(imageNamed: "bridge")] }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let small = [512, 256, 128].map { (side: CGFloat) -> SKTexture in
            let size = CGSize(width: side, height: side)
            return SKTexture(image: UIGraphicsImageRenderer(size: size, format: format).image { context in
                context.cgContext.interpolationQuality = .high
                image.draw(in: CGRect(origin: .zero, size: size))
            })
        }
        return [SKTexture(image: image)] + small
    }()
    private var strips: [Int: SKTexture] = [:]

    /// The first frames do not wait for the pictures.
    init() {
        atlas.preload {}
        SKTexture.preload(floors) {}
    }

    func texture(_ name: String) -> SKTexture {
        if let texture = textures[name] { return texture }
        let texture = atlas.textureNamed(name)
        textures[name] = texture
        return texture
    }

    /// How much of the path one picture of the stones covers. The longest strip fits in three times.
    nonisolated static let stones = 384

    /// The part of the stones that lies at `y` on the path and is `length` units long. The picture repeats without a seam.
    /// `pixels` is how wide it is on the screen: the smallest copy that is still sharp there is taken.
    func bridgeStrip(at y: Int, length: Int, pixels: CGFloat = 1024) -> SKTexture {
        let place = ((y % Self.stones) + Self.stones) % Self.stones
        let copy = floors.lastIndex { $0.size().width >= pixels / 2 } ?? 0, key = (place * 1000 + length) * 10 + copy
        if let strip = strips[key] { return strip }
        let rect = CGRect(x: 0, y: CGFloat(place) / CGFloat(Self.stones), width: 1, height: CGFloat(length) / CGFloat(Self.stones))
        let strip = SKTexture(rect: rect, in: floors[copy])
        strips[key] = strip
        return strip
    }

    /// How high above the lower edge the feet are, as part of the height.
    static func foot(_ name: String) -> CGFloat {
        // White shapes stand exactly where the pictures do that they light up.
        let name = name.hasPrefix("white-") ? String(name.dropFirst(6)) : name
        switch name {
        case "imp", "cord", "cordcut": return 0.07
        case "shrine", "shrinefree": return 0.02
        case "scorch": return 0.34
        case "ward": return 0.42
        case "crystal": return 0.16
        case "wall0", "wall1", "wall2", "wallbroken": return 0.22
        case "post", "post-stone", "lantern": return 0.05
        case "brute", "oni", "hexer": return 0.06
        case "slab", "slab-low": return 0.08
        case "flame": return 0.1
        default:
            if name.hasPrefix("gate-") { return 0.08 }
            if name.hasPrefix("seal") { return 0.02 }
            if name.hasPrefix("spirit-wisp-") { return 0.18 }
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
