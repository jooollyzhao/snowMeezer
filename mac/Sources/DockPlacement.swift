import CoreGraphics

/// In global window-server coordinates, a bottom Dock has one owner across all displays.
struct DockPlacement: Equatable {
    typealias Window = (id: CGWindowID, bounds: CGRect, alpha: Double)
    let screen: CGRect
    let window: CGWindowID?

    static func contains(_ room: CGRect, on screen: CGRect) -> Bool {
        abs(room.maxY - screen.maxY) < 2 && room.midX >= screen.minX && room.midX < screen.maxX
    }

    static func resolve(screens: [CGRect], windows: [Window], reserved: CGRect?) -> DockPlacement? {
        let fallback = reserved.flatMap { room in screens.first { contains(room, on: $0) } }
        // A localized or missing window name is handled by the bundle ID in the tracker.
        // The reserve is a fallback only if no screen has a live Dock window.
        if windows.isEmpty { return fallback.map { DockPlacement(screen: $0, window: nil) } }

        var best: DockPlacement?
        var score: (Double, CGFloat, Int) = (0, 0, 0)
        for candidate in windows {
            for screen in screens {
                let part = candidate.bounds.intersection(screen)
                guard part.width > 2, part.height > 2 else { continue }
                let overlap = part.width * part.height / (candidate.bounds.width * candidate.bounds.height)
                let rank = (candidate.alpha, overlap, screen == fallback ? 1 : 0)
                if rank > score {
                    score = rank
                    best = DockPlacement(screen: screen, window: candidate.id)
                }
            }
        }
        return best
    }
}

#if DIAGNOSTICS
extension DockPlacement {
    static func checkMoves() {
        let primary = CGRect(x: 0, y: 0, width: 1620, height: 1080)
        for second in [CGRect(x: 1620, y: 535, width: 1280, height: 800),
                       CGRect(x: -1280, y: 280, width: 1280, height: 800),
                       primary.offsetBy(dx: 0, dy: -1080),
                       primary.offsetBy(dx: 0, dy: 1080)] {
            let screens = [primary, second]
            for i in 0..<100 {
                let from = screens[i % 2], to = screens[1 - i % 2]
                let stale = CGRect(x: from.midX - 361, y: from.maxY - 58, width: 722, height: 58)
                let live: Window = (21, to, 1)
                let fading: Window = (20, from, 0.6)
                let expected = DockPlacement(screen: to, window: 21)
                precondition(resolve(screens: screens, windows: [live], reserved: stale) == expected)
                precondition(resolve(screens: screens, windows: [fading, live], reserved: stale) == expected)
                precondition(resolve(screens: screens, windows: [live], reserved: nil) == expected)
                precondition(resolve(screens: screens, windows: [], reserved: stale) == DockPlacement(screen: from, window: nil))
                precondition(resolve(screens: screens, windows: [], reserved: nil) == nil)
            }
        }
        print("PASS 400 Dock moves, stale reserves, fading and missing windows")
    }
}
#endif
