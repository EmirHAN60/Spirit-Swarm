import SpriteKit

/// Everything behind and in front of the bridge that does not stand on it: the painted shrine, mist, petals and dark edges.
@MainActor
final class Backdrop {
    /// One layer of the painting, cut out by Tools/cut-backdrop.py. All numbers are pixels of the painting.
    struct Layer {
        let name: String
        let x: Double, y: Double, width: Double, height: Double
        /// How large it is shown. The shrine and its torii are a little smaller than painted,
        /// so both fit between the top of the screen and the bridge.
        let share: Double
        /// How far it slides with the swarm and along the path. The nearer a layer is, the more it moves.
        let move: Double, sway: Double
    }

    /// The painting is this wide, and its road starts at this height, where the bridge of the game ends.
    private static let painted = (width: 941.0, horizon: 475.0)
    /// From back to front.
    static let plan = [
        Layer(name: "backdrop-sky", x: 0, y: 0, width: 941, height: 560, share: 1, move: 0.01, sway: 0),
        Layer(name: "backdrop-woods", x: 0, y: 146, width: 941, height: 414, share: 1, move: 0.03, sway: 1),
        Layer(name: "backdrop-torii", x: 322, y: 98, width: 324, height: 184, share: 0.74, move: 0.04, sway: 2),
        Layer(name: "backdrop-shrine", x: 180, y: 180, width: 584, height: 450, share: 0.74, move: 0.06, sway: 3),
        Layer(name: "backdrop-sakura-left", x: 0, y: 340, width: 236, height: 320, share: 1, move: 0.1, sway: 5),
        Layer(name: "backdrop-sakura-right", x: 706, y: 336, width: 235, height: 324, share: 1, move: 0.1, sway: 5)
    ]

    let behind = SKNode()
    let front = SKNode()
    /// Lies over the far end of the bridge, below everything that stands on it.
    let mist = SKSpriteNode()

    private let deep = SKSpriteNode(color: Theme.deepMist, size: .zero)
    private let layers = Backdrop.plan.map { SKSpriteNode(texture: SKTexture(imageNamed: $0.name)) }
    private let sideBridges = SideBridges()
    private let clouds: [SKSpriteNode]
    private let petals: [SKSpriteNode]
    private let embers: [SKSpriteNode]
    private let edge = SKSpriteNode()
    private let shade = SKSpriteNode()
    private let sidePlace = SKNode()
    private var slide = 0.0
    private var size = CGSize.zero

    init(art: Art) {
        clouds = (0..<9).map { _ in Self.sprite(art.texture("cloud"), color: Theme.cloud) }
        petals = (0..<20).map { _ in Self.sprite(art.texture("petal")) }
        embers = (0..<14).map { _ in
            let ember = Self.sprite(art.texture("spark"), color: Theme.ember)
            ember.blendMode = .add
            return ember
        }
        for (index, node) in ([deep] + layers + clouds).enumerated() {
            node.zPosition = CGFloat(index)
            behind.addChild(node)
        }
        // The side bridges stand in front of the painting. The drifting mist passes before them.
        for sprite in sideBridges.sprites.joined() { sidePlace.addChild(sprite) }
        sidePlace.zPosition = CGFloat(layers.count) + 0.1
        behind.addChild(sidePlace)
        for layer in layers { layer.anchorPoint = CGPoint(x: 0, y: 1) }
        // Nothing shines through these two, so they are drawn without mixing.
        deep.blendMode = .replace
        layers[0].blendMode = .replace
        SKTexture.preload(layers.compactMap(\.texture)) {}
        for (index, node) in (petals + embers + [edge, shade]).enumerated() {
            node.zPosition = CGFloat(index)
            front.addChild(node)
        }
    }

    private static func sprite(_ texture: SKTexture, color: UIColor? = nil) -> SKSpriteNode {
        let sprite = SKSpriteNode(texture: texture)
        if let color {
            sprite.color = color
            sprite.colorBlendFactor = 1
        }
        return sprite
    }

    /// The mist and the dark edges are painted once for each screen size.
    func fit(_ camera: PathCamera) {
        guard camera.size != size, camera.size.width > 0, camera.size.height > 0 else { return }
        size = camera.size
        let width = size.width, height = size.height, unit = CGFloat(camera.unit), horizon = CGFloat(camera.horizon)
        let middle = CGPoint(x: width / 2, y: height / 2)
        deep.size = size
        deep.position = middle
        mist.texture = Art.gradient(Theme.mistColors, stops: [0, 0.36, 0.55, 1])
        mist.size = CGSize(width: width + 40, height: 170 * unit)
        mist.position = CGPoint(x: width / 2, y: horizon - 25 * unit)
        shade.texture = Art.gradient([Theme.shade, Theme.shade.withAlphaComponent(0)], stops: [0, 1])
        shade.size = CGSize(width: width, height: height - horizon)
        shade.position = CGPoint(x: width / 2, y: (height + horizon) / 2)
        edge.texture = Self.paintEdge(size)
        edge.size = size
        edge.position = middle
    }

    func draw(_ camera: PathCamera, swarmX: Double, time: Double) {
        let width = Double(size.width), height = Double(size.height), unit = camera.unit, horizon = camera.horizon
        // Wider than the screen, so the sides of the painting stay out of sight while the layers move.
        let foot = horizon - 12 * unit, scale = max(1.14 * width / Self.painted.width, (height - foot) / Self.painted.horizon)
        slide += (swarmX - slide) * 0.08
        for (sprite, layer) in zip(layers, Self.plan) {
            let full = scale * layer.share, shift = (slide * layer.move + sin(camera.y * 0.0012) * layer.sway) * unit
            sprite.size = CGSize(width: layer.width * full, height: layer.height * full)
            sprite.position = CGPoint(
                x: width / 2 + (layer.x - Self.painted.width / 2) * full - shift, y: foot + (Self.painted.horizon - layer.y) * full
            )
        }
        sideBridges.draw(camera)
        for (index, cloud) in clouds.enumerated() {
            let depth = 0.4 + Self.number(index, 5) * 0.6
            let loop = Self.wrap(camera.y * 0.0011 * depth + Self.number(index, 6))
            let side = index % 2 == 1 ? 1.0 : -1.0, long = (150 + 190 * loop) * unit * depth
            let x = width * (0.5 + side * (0.2 + loop * 0.42)) + sin(time * 0.13 + Double(index)) * 9
            cloud.size = CGSize(width: long, height: long * 0.27)
            cloud.position = CGPoint(x: x, y: horizon * (1 - loop * 0.8))
            cloud.alpha = CGFloat(0.6 * sin(loop * .pi))
        }
        for (index, petal) in petals.enumerated() {
            let seed = Double(index), pace = 0.05 + Self.number(index, 11) * 0.05
            let fall = Self.wrap(time * pace + Self.number(index, 12)), long = (6 + Self.number(index, 13) * 7) * unit
            let drift = Self.number(index, 14) + time * 0.018 + sin(time * 0.8 + seed) * 0.03 - camera.y * 0.0002
            petal.size = CGSize(width: long, height: long * 0.75 * (0.55 + 0.45 * abs(sin(time * 2.1 + seed))))
            petal.position = CGPoint(x: Self.wrap(drift) * (width + 40) - 20, y: height + 15 - fall * (height + 30))
            petal.zRotation = CGFloat(-time * (0.6 + pace * 8) - seed)
            petal.alpha = CGFloat(0.85 * min(1, (1 - fall) * 4))
        }
        for (index, ember) in embers.enumerated() {
            let seed = Double(index), side = Self.number(index, 23) * 0.3, long = (6 + Self.number(index, 24) * 6) * unit
            let rise = Self.wrap(time * (0.05 + Self.number(index, 21) * 0.06) + Self.number(index, 22))
            ember.size = CGSize(width: long, height: long)
            ember.position = CGPoint(x: width * (index % 2 == 1 ? side : 1 - side) + sin(time + seed) * 12, y: height * (0.05 + rise * 0.75))
            ember.alpha = CGFloat(sin(rise * .pi) * (0.6 + 0.4 * sin(time * 7 + seed)))
        }
    }

    /// A number from 0 to 1 that always belongs to the same thing.
    nonisolated static func number(_ index: Int, _ salt: Int) -> Double {
        let value = UInt32(truncatingIfNeeded: index * 73 + salt * 151 + 7) &* 2_654_435_761
        return Double((value ^ (value >> 15)) % 1000) / 1000
    }

    private static func wrap(_ value: Double) -> Double { value - value.rounded(.down) }

    private static func paintEdge(_ size: CGSize) -> SKTexture {
        let small = CGSize(width: size.width / 4, height: size.height / 4)
        let image = UIGraphicsImageRenderer(size: small).image { context in
            let colors = [Theme.night.withAlphaComponent(0).cgColor, Theme.night.withAlphaComponent(0.72).cgColor] as CFArray
            guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) else { return }
            let middle = CGPoint(x: small.width / 2, y: small.height * 0.52)
            context.cgContext.drawRadialGradient(
                gradient, startCenter: middle, startRadius: small.height * 0.3, endCenter: middle, endRadius: small.height * 0.66,
                options: .drawsAfterEndLocation
            )
        }
        return SKTexture(image: image)
    }
}
