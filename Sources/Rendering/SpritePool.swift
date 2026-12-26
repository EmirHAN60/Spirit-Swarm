import SpriteKit

/// Sprites that are used again in every frame. Nothing is created while the crowd stays below its largest size so far.
@MainActor
final class SpritePool {
    private let parent: SKNode
    private let blend: SKBlendMode
    private var sprites: [SKSpriteNode] = []
    private var used = 0
    private var shown = 0

    init(parent: SKNode, blend: SKBlendMode = .alpha, reserve: Int = 0) {
        self.parent = parent
        self.blend = blend
        for _ in 0..<reserve { add() }
    }

    @discardableResult
    private func add() -> SKSpriteNode {
        let sprite = SKSpriteNode()
        sprite.blendMode = blend
        sprite.isHidden = true
        parent.addChild(sprite)
        sprites.append(sprite)
        return sprite
    }

    /// The next free sprite. The caller sets everything that it needs.
    func next(_ texture: SKTexture?) -> SKSpriteNode {
        let sprite = used < sprites.count ? sprites[used] : add()
        used += 1
        sprite.isHidden = false
        sprite.texture = texture
        sprite.zRotation = 0
        sprite.xScale = 1
        sprite.yScale = 1
        sprite.colorBlendFactor = 0
        sprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        return sprite
    }

    /// Hides what this frame did not need.
    func finish() {
        if used < shown { for index in used..<shown { sprites[index].isHidden = true } }
        shown = used
        used = 0
    }
}

/// Rings that lie on the ground: they turn inside a frame that is squashed by the view.
@MainActor
final class RingPool {
    private let parent: SKNode
    private var rings: [(frame: SKNode, sprite: SKSpriteNode)] = []
    private var used = 0

    init(parent: SKNode) { self.parent = parent }

    func next(_ texture: SKTexture) -> (frame: SKNode, sprite: SKSpriteNode) {
        if used == rings.count {
            let frame = SKNode(), sprite = SKSpriteNode()
            frame.addChild(sprite)
            parent.addChild(frame)
            rings.append((frame, sprite))
        }
        let ring = rings[used]
        used += 1
        ring.frame.isHidden = false
        ring.sprite.texture = texture
        return ring
    }

    func finish() {
        for index in used..<rings.count { rings[index].frame.isHidden = true }
        used = 0
    }
}
