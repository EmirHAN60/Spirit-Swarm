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

/// Numbers that pop up, rise and fade. The sprites are used again, and the oldest one makes room when all are busy.
@MainActor
final class WordPool {
    private struct Word {
        let sprite: SKSpriteNode
        var x = 0.0, y = 0.0
        var size: CGFloat = 0
        var age = Double.infinity
    }

    private static let life = 0.87
    private var words: [Word]

    init(parent: SKNode, level: CGFloat) {
        words = (0..<12).map { index in
            let sprite = SKSpriteNode()
            sprite.isHidden = true
            sprite.zPosition = level + CGFloat(index) * 0.1
            // About where the feet of the digits are.
            sprite.anchorPoint = CGPoint(x: 0.5, y: 0.3)
            parent.addChild(sprite)
            return Word(sprite: sprite)
        }
    }

    /// Large words, like the gift of a gate, take the place of all others.
    func say(_ text: String, x: Double, y: Double, color: UIColor, size: CGFloat) {
        clear()
        put(text, x: x, y: y, color: color, size: size)
    }

    /// A small number appears only where it can be read: not over another one, and at most three at a time. Returns whether it did.
    func murmur(_ text: String, x: Double, y: Double, color: UIColor, camera: PathCamera) -> Bool {
        let own = camera.see(x, y), unit = CGFloat(camera.unit)
        var shown = 0
        for word in words where word.age < Self.life {
            shown += 1
            let other = camera.see(word.x, word.y), size = word.size / 22
            let aside = abs(other.point.x - own.point.x)
            let above = abs(other.point.y + CGFloat(30 + word.age * 50) * other.scale - own.point.y - 30 * own.scale)
            if shown == 3 || (aside < 44 * unit * size && above < 24 * unit * size) { return false }
        }
        put(text, x: x, y: y, color: color, size: 22)
        return true
    }

    /// How many can be seen.
    var shown: Int { words.filter { $0.age < Self.life }.count }

    private func put(_ text: String, x: Double, y: Double, color: UIColor, size: CGFloat) {
        guard let index = words.indices.max(by: { words[$0].age < words[$1].age }) else { return }
        let image = Self.picture(text, color: color, size: size), sprite = words[index].sprite
        sprite.setScale(1)
        sprite.texture = SKTexture(image: image)
        sprite.size = image.size
        words[index].x = x
        words[index].y = y
        words[index].size = size
        words[index].age = 0
    }

    /// The color lies on top of the dark outline, so small numbers stay readable. A label node would draw the outline over it.
    static func picture(_ text: String, color: UIColor, size: CGFloat) -> UIImage {
        let base = UIFont.systemFont(ofSize: size, weight: .bold)
        let font = base.fontDescriptor.withDesign(.serif).map { UIFont(descriptor: $0, size: size) } ?? base
        let line = NSAttributedString(string: text, attributes: [
            .font: font, .foregroundColor: Theme.night, .strokeColor: Theme.night, .strokeWidth: -18
        ])
        let face = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
        let edge = (size * 0.12).rounded(.up), full = face.size()
        let format = UIGraphicsImageRendererFormat()
        // Numbers grow up to 1.5 times while they pop.
        format.scale = 3
        let whole = CGSize(width: full.width.rounded(.up) + edge * 2, height: full.height.rounded(.up) + edge * 2)
        return UIGraphicsImageRenderer(size: whole, format: format).image { _ in
            line.draw(at: CGPoint(x: edge, y: edge))
            face.draw(at: CGPoint(x: edge, y: edge))
        }
    }

    func move(_ dt: Double, camera: PathCamera) {
        for index in words.indices {
            let word = words[index]
            word.sprite.isHidden = word.age >= Self.life
            guard word.age < Self.life else { continue }
            let seen = camera.see(word.x, word.y), pop = 1 + 0.5 * max(0, 1 - word.age * 8)
            word.sprite.position = CGPoint(x: seen.point.x, y: seen.point.y + CGFloat(30 + word.age * 50) * seen.scale)
            word.sprite.setScale(seen.scale * CGFloat(pop))
            word.sprite.alpha = CGFloat(min(1, max(0, 2.6 - word.age * 3)))
            words[index].age += dt
        }
    }

    func clear() {
        for index in words.indices {
            words[index].age = .infinity
            words[index].sprite.isHidden = true
        }
    }
}
