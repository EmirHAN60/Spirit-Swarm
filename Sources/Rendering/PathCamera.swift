import CoreGraphics
import Foundation

/// Looks along the bridge from a little above. Far things are smaller and higher on the screen.
struct PathCamera {
    private static let eye = 820.0
    private static let tilt = 1.32
    /// Over the last units below the horizon the bridge bends away, so it ends in the mist and not at the edge of the screen.
    private static let bend = 130.0

    private(set) var size = CGSize.zero
    /// Points for one unit of the path, right in front of the camera.
    private(set) var unit = 1.0
    /// The height of the horizon above the lower edge, in points.
    private(set) var horizon = 0.0
    /// The place on the path at the lower edge.
    private(set) var y = -128.0
    /// The eye leans a little to the side of the swarm, so near things slide past far ones.
    private var side = 0.0
    private var base = 0.0
    /// Up to this height the path is drawn without the bend.
    private var straight = 0.0

    mutating func fit(_ size: CGSize, bottom: CGFloat) {
        self.size = size
        unit = min(Double(size.width) / 326, Double(size.height) / 610)
        base = Double(bottom) + 34 * unit
        horizon = Double(size.height) * 0.795
        straight = (horizon - base) / unit - Self.bend
    }

    mutating func aim(at swarm: Swarm, dt: Double, isNew: Bool) {
        let goal = swarm.phase == .path ? swarm.y - 128 : min(swarm.y - 128, swarm.sealY - 208), pull = isNew ? 1 : min(1, dt * 5)
        y += (goal - y) * pull
        side += (swarm.x * 0.1 - side) * pull
    }

    func see(_ x: Double, _ placeY: Double) -> (point: CGPoint, scale: CGFloat) {
        let far = max(-240, placeY - y)
        var scale = Self.eye / (Self.eye + far)
        var up = far * scale * Self.tilt
        let over = (up - straight) / Self.bend
        if over > 0 {
            up = straight + Self.bend * (1 - exp(-over))
            scale *= exp(-0.5 * over * over / (1 + over))
        }
        scale *= unit
        let screenX = Double(size.width) / 2 + (x - side) * scale, screenY = base + up * unit
        return (CGPoint(x: screenX, y: screenY), CGFloat(scale))
    }

    func shows(_ placeY: Double) -> Bool { placeY > y - 130 && placeY < y + 1450 }

    /// Far things fade into the mist: 1 is clear, 0 is gone.
    func clear(_ placeY: Double) -> CGFloat { CGFloat(min(1, max(0, 1.7 - (placeY - y) / 900))) }

    /// Close things cover those behind them.
    func depth(_ placeY: Double) -> CGFloat { CGFloat(100 + (1500 - (placeY - y)) * 0.1) }
}
