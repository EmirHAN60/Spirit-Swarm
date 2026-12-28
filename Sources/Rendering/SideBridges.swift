import SpriteKit

/// Wooden bridges that lead from both sides to the lane, cut out by Tools/cut-side-bridges.py. `drawSideBridges` in Web/src/view.js draws the same.
/// They belong to the backdrop, so the lane covers their inner ends and nothing of them can cover a gate or a spirit.
@MainActor
final class SideBridges {
    /// One pair comes every `gap` units and is `deep` units long on the path.
    nonisolated static let gap = 1100.0, first = 620.0, deep = 230.0
    /// Where the railings end, just under the edge of the lane.
    nonisolated static let end = 162.0
    /// They come out of the mist from here on, and never get fully clear.
    nonisolated static let far = 1400.0, most = 0.9

    /// Far railing, deck and near railing with its posts. The pictures show the left side. Sizes are units of the path.
    enum Piece: String, CaseIterable {
        case back = "side-bridge-back", deck = "side-bridge-deck", front = "side-bridge-front"

        var size: CGSize {
            switch self {
            case .back: CGSize(width: 387, height: 55)
            case .deck: CGSize(width: 480, height: 72)
            case .front: CGSize(width: 384, height: 195)
            }
        }
    }

    /// Three pieces for the left side and three for the right. Two pairs are the most that can be in sight at once, so these twelve sprites are all there ever are.
    private(set) var sprites: [[SKSpriteNode]] = []

    init() {
        let textures = Piece.allCases.map { SKTexture(imageNamed: $0.rawValue) }
        SKTexture.preload(textures) {}
        for _ in 0..<2 {
            let pair = (textures + textures).map { SKSpriteNode(texture: $0) }
            for sprite in pair {
                sprite.anchorPoint = CGPoint(x: 1, y: 0)
                sprite.isHidden = true
            }
            sprites.append(pair)
        }
    }

    /// Where the pairs in sight stand on the path. The nearest comes first.
    nonisolated static func places(from eye: Double) -> [Double] {
        let nearest = ((eye - 60 - first) / gap).rounded(.up)
        return [nearest, nearest + 1].map { first + $0 * gap }.filter { $0 - eye <= far }
    }

    /// Both ends of the deck follow the same curve of depth as the lane, so the bridges stay joined to it.
    func draw(_ camera: PathCamera) {
        let places = Self.places(from: camera.y)
        for (index, pair) in sprites.enumerated() {
            guard index < places.count else {
                for sprite in pair { sprite.isHidden = true }
                continue
            }
            let y = places[index], clear = CGFloat(min(1, max(0, (Self.far - y + camera.y) / 450)) * Self.most)
            for (place, sprite) in pair.enumerated() {
                let piece = Piece.allCases[place % 3], side = place < 3 ? -1.0 : 1
                let near = camera.see(side * Self.end, y), far = camera.see(side * Self.end, y + Self.deep), middle = (near.scale + far.scale) / 2
                sprite.isHidden = false
                // The size counts for an upright picture, so the right side is turned around after it is set.
                sprite.xScale = 1
                sprite.alpha = clear
                // The farther pair lies behind the nearer one.
                sprite.zPosition = CGFloat(place % 3) * 0.1 + (index == 0 ? 0.4 : 0)
                switch piece {
                case .back:
                    sprite.size = CGSize(width: piece.size.width * far.scale, height: piece.size.height * far.scale)
                    sprite.position = far.point
                case .deck:
                    // It reaches farther under the lane than the railings do.
                    sprite.size = CGSize(width: piece.size.width * middle, height: far.point.y - near.point.y)
                    sprite.position = CGPoint(x: far.point.x - CGFloat(side * (Self.end - 120)) * middle, y: near.point.y)
                case .front:
                    // Its posts reach far below the lane.
                    sprite.size = CGSize(width: piece.size.width * near.scale, height: piece.size.height * near.scale)
                    sprite.position = CGPoint(x: near.point.x, y: near.point.y - 139 * near.scale)
                }
                sprite.xScale = side < 0 ? 1 : -1
            }
        }
    }
}
