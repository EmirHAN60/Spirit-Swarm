import SpriteKit

/// Runs the rules in steps of a fixed length and draws the result.
@MainActor
final class GameScene: SKScene {
    enum Mode {
        /// The swarm walks by itself behind the main menu.
        case parade
        case play
        /// The picture stands still.
        case held
        /// The rules stand still, but the picture goes on, as behind a result.
        case rest
    }

    var mode = Mode.parade
    private(set) var swarm = Swarm(number: 1)
    var onStep: (Swarm) -> Void = { _ in }
    /// Once before each picture, for everything that must not pile up within a frame.
    var onFrame: () -> Void = {}
    /// The run ended, and its last moment was shown.
    var onEnd: (Swarm) -> Void = { _ in }

    /// How far the finger went since the last step, in points.
    private var drag = 0.0
    private(set) var isHeld = false

    private let world: WorldNode
    private var before: TimeInterval?
    private var spare = 0.0
    /// Until the end of the run is told.
    private var ending: Double?

    init(art: Art) {
        world = WorldNode(art: art)
        super.init(size: CGSize(width: 390, height: 844))
        scaleMode = .resizeFill
        backgroundColor = Theme.night
        addChild(world)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Created in code") }

    func arrange(size: CGSize, insets: UIEdgeInsets) {
        if self.size != size { self.size = size }
        world.fit(size, bottom: insets.bottom)
    }

    func start(number: Int, levels: UpgradeLevels, skin: String, aura: String, mode: Mode) {
        swarm = Swarm(number: number, levels: levels)
        self.mode = mode
        ending = nil
        world.skin = skin
        world.aura = aura
        world.reset()
        letGo()
    }

    func wear(skin: String, aura: String) {
        world.skin = skin
        world.aura = aura
    }

    func revive() {
        swarm.revive()
        ending = nil
        letGo()
        mode = .play
    }

    // MARK: One finger

    func touch() {
        drag = 0
        isHeld = true
    }

    func pull(_ dx: CGFloat) {
        if isHeld { drag += Double(dx) }
    }

    func letGo() {
        drag = 0
        isHeld = false
    }

    // MARK: The clock

    override func update(_ currentTime: TimeInterval) {
        // After a pause the lost time is not caught up.
        let dt = min(0.1, max(0, currentTime - (before ?? currentTime)))
        before = currentTime
        advance(dt)
    }

    /// Moves the game on by the time of one frame. The tests call it too.
    func advance(_ dt: Double) {
        guard mode != .held else { return }
        onFrame()
        if world.isHolding {
            // A heavy hit holds the rules for a blink. The picture almost stands still.
            world.wait(dt)
            world.draw(swarm, dt: dt * 0.2)
            return
        }
        if mode != .rest {
            spare += dt
            var steps = 0
            while spare >= GameConfig.step, mode != .held, mode != .rest, !world.isHolding {
                spare -= GameConfig.step
                steps += 1
                if steps <= 6 { step() }
            }
        }
        world.draw(swarm, dt: dt)
        countDown(dt)
    }

    private func step() {
        guard ending == nil else { return }
        if mode == .parade {
            let move = Pilot.decide(swarm)
            swarm.advance(dx: move.dx, isHeld: move.isHeld)
            world.note(swarm)
            if swarm.phase == .ritual || swarm.isOver {
                swarm = Swarm(number: swarm.stage.number, levels: swarm.levels)
                world.reset()
            }
            return
        }
        #if DEBUG
        if let demo = DebugDemo.shared {
            let move = Pilot.decide(swarm)
            swarm.advance(dx: move.dx, isHeld: move.isHeld)
            finishStep()
            if demo.isReached(swarm) { mode = .held }
            if demo.isOver(swarm) {
                for _ in 0..<2 {
                    swarm.phase = .lost
                    if !swarm.wasRevived { swarm.revive() }
                }
                swarm.spirits = []
                finishStep()
            }
            return
        }
        #endif
        swarm.advance(dx: drag / (world.camera.unit * 0.8), isHeld: isHeld)
        drag = 0
        finishStep()
    }

    private func finishStep() {
        world.note(swarm)
        onStep(swarm)
        // Long enough to read why.
        if swarm.isOver { ending = 1.1 }
    }

    private func countDown(_ dt: Double) {
        guard mode == .play, let left = ending else { return }
        ending = left - dt
        guard left - dt <= 0 else { return }
        ending = nil
        mode = .rest
        onEnd(swarm)
    }
}
