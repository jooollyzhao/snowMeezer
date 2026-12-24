import Foundation

/// The wind set from the menu, which blows over the breeze.
struct Wind: Equatable {
    /// From 0, still, to 1.
    var strength: Double
    /// Which way it blows, in degrees clockwise from straight up.
    var direction: Double

    static let calm = Wind(strength: 0, direction: 90)

    init(strength: Double, direction: Double) {
        self.strength = min(max(strength, 0), 1)
        let degrees = direction.truncatingRemainder(dividingBy: 360)
        self.direction = degrees < 0 ? degrees + 360 : degrees
    }

    /// x to the right, y up.
    init(vector: SIMD2<Double>) {
        self.init(strength: (vector.x * vector.x + vector.y * vector.y).squareRoot(), direction: atan2(vector.x, vector.y) * 180 / .pi)
    }

    /// x to the right, y up.
    var vector: SIMD2<Float> {
        let angle = direction * .pi / 180
        return SIMD2(Float(strength * sin(angle)), Float(strength * cos(angle)))
    }

    /// The strength and an arrow the way it blows, or calm.
    var summary: String {
        guard strength > 0 else { return tr("calm") }
        let arrows = ["↑", "↗", "→", "↘", "↓", "↙", "←", "↖"]
        return "\(Int((strength * 100).rounded()))% \(arrows[Int((direction + 22.5) / 45) % 8])"
    }

}

/// Share one timeline between the menu, existing displays and newly attached displays.
struct WanderingWind {
    enum Interval: Int, CaseIterable {
        case quick = 10, normal = 20, slow = 45
    }

    let interval: Interval
    private let start: Double
    private let seed: UInt64
    private let turn = 4.0
    private var period: Double { Double(interval.rawValue) }

    init(interval: Interval, start: Double = ProcessInfo.processInfo.systemUptime,
         seed: UInt64 = .random(in: 1...UInt64.max)) {
        self.interval = interval
        self.start = start
        self.seed = seed
    }

    /// Rescale only the steady part of the cycle. A turn already in progress finishes on time.
    func retimed(to next: Interval, at time: Double) -> Self {
        let elapsed = max(0, time - start)
        let cycle = floor(elapsed / period)
        let into = elapsed - cycle * period
        let newPeriod = Double(next.rawValue)
        let shift = (newPeriod - period) * (cycle + min(1, into / (period - turn)))
        return Self(interval: next, start: start - shift, seed: seed)
    }

    func sample(at time: Double) -> Wind {
        let elapsed = max(0, time - start)
        let k = Int64(elapsed / period)
        let remaining = Double(k + 1) * period - elapsed
        var wind = target(k)
        if remaining < turn {
            let next = target(k + 1)
            let t = 1 - remaining / turn
            let ease = t * t * t * (t * (6 * t - 15) + 10)
            // Rotate through the shorter arc so opposing winds never cancel or jump.
            let delta = (next.direction - wind.direction).remainder(dividingBy: 360)
            wind = Wind(strength: wind.strength + (next.strength - wind.strength) * ease,
                        direction: wind.direction + delta * ease)
        }
        let gusts = 1 + 0.12 * sin(time * 0.83) * sin(time * 0.29 + 1.3)
        return Wind(strength: wind.strength * gusts, direction: wind.direction)
    }

    // Every pair contains both horizontal directions, in random order.
    private func blowsRight(_ k: Int64) -> Bool {
        (unit(k / 2, 2) < 0.5) == k.isMultiple(of: 2)
    }

    private func target(_ k: Int64) -> Wind {
        let right = blowsRight(k)
        var tilt = 80 * unit(k, 3) - 40
        // Two adjacent pairs may meet on the same side. In that case tilt the
        // other way by at least 40 degrees, without repeating a heading.
        if k > 0 && right == blowsRight(k - 1) {
            let previousTilt = 80 * unit(k - 1, 3) - 40
            tilt = (previousTilt < 0 ? 1 : -1) * (40 + 10 * unit(k, 4))
        }
        let strength = unit(k, 0) < 0.8 ? 0.24 + 0.24 * unit(k, 1) : 0.48 + 0.22 * unit(k, 1)
        return Wind(strength: strength, direction: (right ? 1 : -1) * (90 + tilt))
    }

    /// A number from 0 to 1 for `k` and `salt`, the same every time this launch.
    private func unit(_ k: Int64, _ salt: UInt64) -> Double {
        var z = seed &+ UInt64(bitPattern: k) &* 0x9E37_79B9_7F4A_7C15 &+ salt &* 0xD1B5_4A32_D192_ED03
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        z ^= z >> 31
        return Double(z >> 11) / Double(UInt64(1) << 53)
    }
}
