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

/// Numbers that pop up, rise and fade. The labels are used again, and the oldest one makes room when all are busy.
@MainActor
final class WordPool {
    private struct Word {
        /// The dark outline. The colored number lies on top of it, so a small one stays readable.
        let label: SKLabelNode
        let face: SKLabelNode
        var x = 0.0, y = 0.0
        var age = Double.infinity
    }

    private static let life = 0.87
    private var words: [Word]

    init(parent: SKNode, level: CGFloat) {
        words = (0..<12).map { index in
            let label = SKLabelNode()
            label.isHidden = true
            label.zPosition = level + CGFloat(index) * 0.1
            let face = SKLabelNode()
            face.zPosition = 0.05
            label.addChild(face)
            parent.addChild(label)
            return Word(label: label, face: face)
        }
    }

    func say(_ text: String, x: Double, y: Double, color: UIColor, size: CGFloat) {
        guard let index = words.indices.max(by: { words[$0].age < words[$1].age }) else { return }
        let base = UIFont.systemFont(ofSize: size, weight: .heavy)
        let font = base.fontDescriptor.withDesign(.serif).map { UIFont(descriptor: $0, size: size) } ?? base
        // A negative width draws the outline and the inside.
        words[index].label.attributedText = NSAttributedString(string: text, attributes: [
            .font: font, .foregroundColor: Theme.night, .strokeColor: Theme.night, .strokeWidth: -18
        ])
        words[index].face.attributedText = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
        words[index].x = x
        words[index].y = y
        words[index].age = 0
    }

    func move(_ dt: Double, camera: PathCamera) {
        for index in words.indices {
            let word = words[index]
            word.label.isHidden = word.age >= Self.life
            guard word.age < Self.life else { continue }
            let seen = camera.see(word.x, word.y), pop = 1 + 0.5 * max(0, 1 - word.age * 8)
            word.label.position = CGPoint(x: seen.point.x, y: seen.point.y + CGFloat(30 + word.age * 50) * seen.scale)
            word.label.setScale(seen.scale * CGFloat(pop))
            word.label.alpha = CGFloat(min(1, max(0, 2.6 - word.age * 3)))
            words[index].age += dt
        }
    }

    func clear() {
        for index in words.indices {
            words[index].age = .infinity
            words[index].label.isHidden = true
        }
    }
}
