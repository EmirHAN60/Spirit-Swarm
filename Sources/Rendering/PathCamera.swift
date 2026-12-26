import CoreGraphics

/// Looks along the path from a little above. Far things are smaller and higher on the screen.
struct PathCamera {
    private static let eye = 820.0
    private static let tilt = 1.32

    private(set) var size = CGSize.zero
    /// Points for one unit of the path, right in front of the camera.
    private(set) var unit = 1.0
    private var base = 0.0
    /// The place on the path at the lower edge.
    private(set) var y = -128.0

    mutating func fit(_ size: CGSize, bottom: CGFloat) {
        self.size = size
        unit = min(Double(size.width) / 326, Double(size.height) / 610)
        base = Double(bottom) + 34 * unit
    }

    mutating func aim(at swarm: Swarm, dt: Double, isNew: Bool) {
        let goal = swarm.phase == .path || swarm.y < swarm.arena ? swarm.y - 128 : swarm.arena - 84
        y += (goal - y) * (isNew ? 1 : min(1, dt * 5))
    }

    func see(_ x: Double, _ placeY: Double) -> (point: CGPoint, scale: CGFloat) {
        let far = max(-240, placeY - y)
        let scale = Self.eye / (Self.eye + far) * unit
        let screenX = Double(size.width) / 2 + x * scale, screenY = base + far * scale * Self.tilt
        return (CGPoint(x: screenX, y: screenY), CGFloat(scale))
    }

    func shows(_ placeY: Double) -> Bool { placeY > y - 130 && placeY < y + 1450 }

    /// Close things cover those behind them.
    func depth(_ placeY: Double) -> CGFloat { CGFloat(100 + (1500 - (placeY - y)) * 0.1) }
}
