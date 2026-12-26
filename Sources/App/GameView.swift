import SpriteKit
import SwiftUI

struct GameView: UIViewRepresentable {
    let model: GameModel

    func makeUIView(context: Context) -> GameSKView { GameSKView(model: model) }
    func updateUIView(_ uiView: GameSKView, context: Context) {}
}

/// Hosts the scene, keeps it inside the window and passes one finger on.
final class GameSKView: SKView {
    private let model: GameModel
    private var finger: UITouch?

    init(model: GameModel) {
        self.model = model
        super.init(frame: .zero)
        ignoresSiblingOrder = true
        isMultipleTouchEnabled = true
        preferredFramesPerSecond = 60
        model.view = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("The game view is created in code") }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0, bounds.height > 0 else { return }
        model.scene.arrange(size: bounds.size, insets: window?.safeAreaInsets ?? safeAreaInsets)
        if scene == nil { presentScene(model.scene) }
    }

    // MARK: Touch

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard finger == nil, model.screen == nil, let touch = touches.first else { return }
        finger = touch
        model.scene.touch()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let finger, touches.contains(finger) else { return }
        let now = finger.location(in: self), before = finger.previousLocation(in: self)
        model.scene.pull(dx: now.x - before.x, dy: before.y - now.y)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { lift(touches) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { lift(touches) }

    private func lift(_ touches: Set<UITouch>) {
        guard let finger, touches.contains(finger) else { return }
        self.finger = nil
        model.scene.letGo()
    }
}
