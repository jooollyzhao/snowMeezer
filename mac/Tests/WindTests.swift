// From mac/ run swiftc Sources/Wind.swift Tests/WindTests.swift -o /tmp/windcheck && /tmp/windcheck
import Foundation

// Standalone test binary without the app's localization bundle.
func tr(_ key: String) -> String { key }

@main
enum WindTests {
    static func distance(_ a: Wind, _ b: Wind) -> Double {
        abs((a.direction - b.direction).remainder(dividingBy: 360))
    }

    static func main() {
        let start = 127_841.875
        for interval in WanderingWind.Interval.allCases {
            let period = Double(interval.rawValue)
            var smallestTurn = 180.0
            for seed in 1...32 {
                let wind = WanderingWind(interval: interval, start: start, seed: UInt64(seed))
                for k in 0..<100 {
                    let begin = start + Double(k) * period
                    let end = begin + period
                    let a = wind.sample(at: begin)
                    let b = wind.sample(at: end)
                    let turn = distance(a, b)
                    smallestTurn = min(turn, smallestTurn)
                    precondition(turn >= 40)
                    if k.isMultiple(of: 2) { precondition(a.vector.x * b.vector.x < 0) }
                    precondition(distance(a, wind.sample(at: end - 4)) < 1e-8)
                    precondition(abs(distance(a, wind.sample(at: end - 2)) - turn / 2) < 1e-8)
                    for now in [begin, begin + 1, end - 4, end - 3.75, end - 2, end - 0.01, end] {
                        let sample = wind.sample(at: now)
                        precondition(sample == wind.sample(at: now))
                        precondition(sample.strength > 0 && sample.strength <= 1)
                        precondition(distance(sample, wind.sample(at: now + 0.0001)) < 0.01)
                        for next in WanderingWind.Interval.allCases {
                            let retimed = wind.retimed(to: next, at: now)
                            let changed = retimed.sample(at: now)
                            precondition(distance(changed, sample) < 1e-7)
                            precondition(abs(changed.strength - sample.strength) < 1e-7)
                            if now >= end - 4 && now < end {
                                precondition(distance(retimed.sample(at: end), b) < 1e-7)
                            }
                        }
                    }
                }
            }
            print("PASS", interval.rawValue, "seconds, 3200 transitions, smallest turn", smallestTurn)
        }
    }
}
