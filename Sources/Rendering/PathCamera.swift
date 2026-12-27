import CoreGraphics
import Foundation

/// Looks along the bridge towards the shrine, with real perspective: far things are smaller, closer together and slower.
struct PathCamera {
    /// How far the eye is behind the lower edge. At this distance ahead everything is half as large.
    static let eye = 560.0
    /// The bridge ends below the shrine. All lines meet this many units higher, in the shrine itself.
    private static let shrine = 60.0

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
    /// From the lower edge up to the point where all lines meet, in units.
    private var rise = 1.0
    /// The bridge is drawn up to here, and it is this small there.
    private(set) var end = 0.0
    private var least = 1.0

    mutating func fit(_ size: CGSize, bottom: CGFloat) {
        self.size = size
        unit = min(Double(size.width) / 326, Double(size.height) / 610)
        base = Double(bottom) + 34 * unit
        horizon = Double(size.height) * 0.795
        rise = (horizon - base) / unit + Self.shrine
        least = Self.shrine / rise
        end = Self.eye / least - Self.eye
    }

    mutating func aim(at swarm: Swarm, dt: Double, isNew: Bool) {
        let goal = swarm.phase == .path ? swarm.y - 128 : min(swarm.y - 128, swarm.sealY - 208), pull = isNew ? 1 : min(1, dt * 5)
        y += (goal - y) * pull
        side += (swarm.x * 0.1 - side) * pull
    }

    /// How large things are at this place, compared with the lower edge.
    func share(_ placeY: Double) -> Double { Self.eye / (Self.eye + max(-240, placeY - y)) }

    /// The one curve of depth, for the floor, the railing, shadows and everything that stands on the bridge:
    /// twice as far from the eye is half as large, and half as far below the point where all lines meet.
    func see(_ x: Double, _ placeY: Double) -> (point: CGPoint, scale: CGFloat) {
        let share = self.share(placeY), scale = share * unit
        return (CGPoint(x: Double(size.width) / 2 + (x - side) * scale, y: base + rise * (1 - share) * unit), CGFloat(scale))
    }

    /// How much a circle on the floor is squashed at this place.
    func tilt(_ placeY: Double) -> CGFloat { CGFloat(rise / Self.eye * share(placeY)) }

    /// The bridge itself stays clear almost to its end.
    func clearFloor(_ placeY: Double) -> CGFloat { CGFloat(min(1, max(0, (share(placeY) / least - 1) * 2))) }

    /// The strips of the floor from the lower edge to the horizon. The farther away, the longer a strip is on the path,
    /// so all of them are a few points high on the screen.
    func eachStrip(_ draw: (_ y: Int, _ length: Int) -> Void) {
        var place = Int(((y - 96) / 8).rounded(.down)) * 8, length = 8
        while Double(place) < y + end {
            let share = self.share(Double(place)), best = share > 0.7 ? 8 : share > 0.45 ? 16 : share > 0.3 ? 32 : share > 0.2 ? 64 : 128
            // A longer strip starts only where the picture of the stones can be cut that way.
            while length < best, place % (length * 2) == 0 { length *= 2 }
            draw(place, length)
            place += length
        }
    }

    func shows(_ placeY: Double) -> Bool { placeY > y - 130 && placeY < y + 1450 }

    /// Far things fade into the mist: 1 is clear, 0 is gone.
    func clear(_ placeY: Double) -> CGFloat { CGFloat(min(1, max(0, 1.7 - (placeY - y) / 900))) }

    /// Close things cover those behind them.
    func depth(_ placeY: Double) -> CGFloat { CGFloat(60 + 160 * share(placeY)) }
}
