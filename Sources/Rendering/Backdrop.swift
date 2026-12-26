import SpriteKit

/// Everything behind and in front of the bridge that does not stand on it: sky, mountains, mist, petals and dark edges.
@MainActor
final class Backdrop {
    let behind = SKNode()
    let front = SKNode()
    /// Lies over the far end of the bridge, below everything that stands on it.
    let mist = SKSpriteNode()

    private let sky = SKSpriteNode()
    private let moon = SKSpriteNode(texture: SKTexture(imageNamed: "moon"))
    private let hills = (0..<3).map { SKSpriteNode(texture: SKTexture(imageNamed: "hills\($0)")) }
    private let clouds: [SKSpriteNode]
    private let petals: [SKSpriteNode]
    private let embers: [SKSpriteNode]
    private let edge = SKSpriteNode()
    private let shade = SKSpriteNode()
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
        for (index, node) in ([sky, moon] + hills + clouds).enumerated() {
            node.zPosition = CGFloat(index)
            behind.addChild(node)
        }
        for hill in hills { hill.anchorPoint = CGPoint(x: 0.5, y: 0) }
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

    /// The still layers are painted once for each screen size.
    func fit(_ camera: PathCamera) {
        guard camera.size != size, camera.size.width > 0, camera.size.height > 0 else { return }
        size = camera.size
        let width = size.width, height = size.height, unit = CGFloat(camera.unit), horizon = CGFloat(camera.horizon)
        let middle = CGPoint(x: width / 2, y: height / 2)
        sky.texture = Self.paintSky(size, horizon: height - horizon)
        sky.size = size
        sky.position = middle
        moon.size = CGSize(width: 160 * unit, height: 160 * unit)
        moon.position = CGPoint(x: width * 0.79, y: height - (height - horizon) * 0.62)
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
        let wide = max(600 * unit, width * 1.3)
        slide += (swarmX - slide) * 0.08
        for (index, layer) in [(0.05, 4.0, 0.72), (0.1, 10, 0.68), (0.2, 26, 0.62)].enumerated() {
            let (move, drop, share) = layer, near = Double(index + 1)
            let sway = sin(camera.y * 0.0006 * near) * 16 * near
            hills[index].size = CGSize(width: wide * share, height: wide * share * 0.3)
            hills[index].position = CGPoint(x: width / 2 - (slide * move + sway) * unit, y: horizon - drop * unit)
        }
        for (index, cloud) in clouds.enumerated() {
            let depth = 0.4 + Self.number(index, 5) * 0.6
            let loop = Self.wrap(camera.y * 0.0011 * depth + Self.number(index, 6))
            let side = index % 2 == 1 ? 1.0 : -1.0, long = (150 + 190 * loop) * unit * depth
            let x = width * (0.5 + side * (0.2 + loop * 0.42)) + sin(time * 0.13 + Double(index)) * 9
            cloud.size = CGSize(width: long, height: long * 0.27)
            cloud.position = CGPoint(x: x, y: horizon * (1 - loop * 0.8))
            cloud.alpha = CGFloat(0.42 * sin(loop * .pi))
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

    private static func paintSky(_ size: CGSize, horizon: CGFloat) -> SKTexture {
        let at = horizon / size.height
        // Stops up to 1 lie above the horizon, those after it below.
        let stops = Theme.skyStops.map { $0 < 1 ? $0 * at : at + ($0 - 1) * (1 - at) }
        let image = UIGraphicsImageRenderer(size: size).image { context in
            let page = context.cgContext, colors = Theme.skyColors.map(\.cgColor) as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: stops) {
                page.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
            for index in 0..<46 {
                let radius = 0.5 + number(index, 4), x = number(index, 1) * Double(size.width), y = number(index, 2) * Double(horizon) * 0.8
                page.setFillColor(Theme.star.withAlphaComponent(0.25 + number(index, 3) * 0.6).cgColor)
                page.fillEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
            }
        }
        return SKTexture(image: image)
    }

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
