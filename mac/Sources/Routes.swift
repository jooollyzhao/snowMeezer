import AppKit
import simd

// Ordered from left to right on the display. Keeping the two halves of the
// shelf separate leaves space in the middle for the snowman.
enum Walk: Int, CaseIterable {
    case west, topWest, topEast, east
    var onDock: Bool { self == .topWest || self == .topEast }
    var side: Float { self == .west || self == .topWest ? -1 : 1 }
    var other: Walk {
        switch self {
        case .west: return .topWest
        case .topWest: return .west
        case .topEast: return .east
        case .east: return .topEast
        }
    }
}

struct Run {
    var lo, hi: Float
    var capacity: Int
    func clamp(_ x: Float) -> Float { min(hi,max(lo,x)) }
    init(_ a:Float,_ b:Float,_ padding:Float,_ spacing:Float) {
        let mid = (a+b)*0.5
        lo = min(mid,a+padding); hi = max(mid,b-padding)
        capacity = b-a+0.5 < padding*2 ? 0 : 1+Int((hi-lo)/spacing)
    }
}

struct Playground {
    let runs:[Run]
    let scale, west, east, friendX: Float
    let initial: [Walk]
    let hasFriend, canTravel: Bool
    subscript(_ lane:Walk) -> Run { runs[lane.rawValue] }

    init(_ shelf:SnowLayer, screen:Float, snow:Bool) {
        let x0 = max(0,shelf.base.x), x1 = min(screen,shelf.base.x+shelf.width)
        west=x0; east=x1
        let width=x1-x0, mid=(x0+x1)*0.5
        let want=KittenTroupe.count
        let both=KittenTroupe.roam
        let chosen:Float = [0.395,0.515,0.69][KittenTroupe.sizing]
        let gap=max(x0,screen-x1)
        // Make room on a compact display, without ever using an icon as a floor.
        var s=chosen
        if both && gap >= 46 && gap < 136*s+4 { s=max(0.325,(gap-4)/136) }
        if width < 295*s { s=min(s,max(0.32,width/295)) }
        scale=s
        let step=134*s
        let friend = snow && KittenTroupe.friend && (width >= 390*s + 16 || want==0)
        hasFriend=friend
        let split = mid, reserved: Float = friend ? 51*s : 0
        friendX = split
        let pad=65*s
        var paths=[Run(2,x0-2,pad,step), Run(x0+4,split-reserved,pad,step),
                   Run(split+reserved,x1-4,pad,step), Run(x1+2,screen-2,pad,step)]
        if width >= 80 && paths[1].capacity+paths[2].capacity == 0 {
            paths[1]=Run(x0,x1,min(pad,width*0.45),step)
        }
        if !both || paths[1].capacity==0 { paths[0].capacity=0 }
        if !both || paths[2].capacity==0 { paths[3].capacity=0 }
        runs=paths
        let lower=paths[0].capacity+paths[3].capacity
        let upper=paths[1].capacity+paths[2].capacity
        canTravel=lower>0 && upper>0 && both
        // Reserve one place to move into on very short shelves.
        let count = min(want, canTravel ? upper+lower-1 : (both ? min(3,upper) : upper))
        var plan=[Walk](), occupancy=[0,0,0,0]
        let startTop = min(upper, max(count-lower, count==1 ? 1 : min(3,(count+1)/2)))
        for i in 0..<max(0,count) {
            let deck = i < startTop
            var lane:Walk = deck ? (i%2==0 ? .topEast : .topWest) : (i%2==0 ? .east : .west)
            if occupancy[lane.rawValue] >= paths[lane.rawValue].capacity {
                lane = Walk(rawValue:3-lane.rawValue)!
            }
            plan.append(lane); occupancy[lane.rawValue]+=1
        }
        initial=plan
    }
    func feet(_ lane:Walk, _ x:Float, _ snow:SnowSimulation, _ shelf:SnowLayer) -> Float {
        if !lane.onDock { return snow.floorForKitten(at:x) }
        let top = shelf.surface(shelf.clampedIndex(at:x))
        return max(shelf.base.y,top-min(2.1,max(0,top-shelf.base.y)*0.4))
    }
    func ends(side:Float, snow:SnowSimulation, shelf:SnowLayer) -> (V2,V2) {
        let outside:Walk = side < 0 ? .west : .east
        let edge = side < 0 ? west:east
        let foot = self[outside].clamp(edge + side * max(47,scale*93))
        let top = edge - side * min(17, scale*31)
        let y=feet(outside.other,top,snow,shelf)
        return (V2(foot, min(y-13,feet(outside,foot,snow,shelf))), V2(top,y))
    }
}

struct Ladder {
    var low, high: V2
    var opacity:Float
    var rungs:Int
    var descending:Bool
    var stage:Float
    var t:Float
    var bounds: CGRect {
        CGRect(x:CGFloat(min(low.x,high.x))-19,y:CGFloat(low.y)-16,width:CGFloat(abs(high.x-low.x))+38,height:CGFloat(max(0,high.y-low.y))+40).integral
    }
}

struct Crossing {
    let id:Int
    let from:Walk
    var goingUp:Bool { !from.onDock }
    var side:Float { from.side }
    var elapsed:Float = -1
    var low = V2.zero, high = V2.zero
    var rungs=7
    var duration:Float { 0.255*Float(rungs) }
    var end:Float { 0.49 + duration }
    var planted=false
}
