import SpriteKit

/// The pictures in Resources/Assets.xcassets/Game.spriteatlas. They are drawn in Web/src/art.js and saved by Tools/export-art.js.
/// All of them share one atlas, so SpriteKit can draw the whole crowd in a few passes.
@MainActor
final class Art {
    private let atlas = SKTextureAtlas(named: "Game")
    private var textures: [String: SKTexture] = [:]

    /// The first frames do not wait for the pictures.
    init() { atlas.preload {} }

    func texture(_ name: String) -> SKTexture {
        if let texture = textures[name] { return texture }
        let texture = atlas.textureNamed(name)
        textures[name] = texture
        return texture
    }

    /// How high above the lower edge the feet are, as part of the height.
    static func foot(_ name: String) -> CGFloat {
        switch name {
        case "imp", "shrine", "shrinebroken", "mushrooms", "fern": 0.14
        case "wall", "wallbroken": 0.16
        case "shield": 0.38
        case "tree0", "tree1": 0.05
        case "hexer", "stone": 0.08
        case "brute": 0.1
        default:
            if name.hasPrefix("gate-") { 0.12 } else if name.hasPrefix("obelisk-") { 0.1 } else if name.hasPrefix("spirit-") { 0.24 } else { 0.5 }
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
