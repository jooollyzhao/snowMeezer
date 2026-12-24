import AppKit
import simd

typealias V2 = SIMD2<Float>
private func clamp01(_ x: Float) -> Float { min(max(x,0),1) }

struct Kitten {
    var outfit: Int
    var lane: Walk = .topWest
    var climb: Float = 0, grip: Float = 0, climbFace: Float = 0
    var routeZ: Float = 0, lastTrip: Float = -100
    var shadowAlpha: Float = 1
    var entry: Float = 0
    var opacity: Float = 1
    var point = V2.zero
    var target: Float = 0, speed: Float = 0, pause: Float = 0
    var scale: Float = 0.52, direction: Float = 1, stridePhase: Float = 0, gait: Float = 0
    var hop: Float = 0, lift: Float = 0, leap: Float = 2, leapDelay: Float = 4
    var eyes = V2.zero
    var tilt: Float = 0, blink: Float = 0, squint: Float = 0, smile: Float = 0
    var alert: Float = 0, nuzzle: Float = 0, throwing: Float = 0, hit: Float = 0
    var nap: Float = 0, doze: Float = 0, grooming: Float = 0, cap: Float = 0
    var roll: Float = 0, rear: Float = 0, life: Float = 0, waitBlink: Float = 1
    var nextIdle: Float = 9, look: Float = 0, blinkClock: Float = 1
    var shadow: Float = 0
    var frame: CGRect {
        let x = CGFloat(point.x), y = CGFloat(point.y + hop), s = CGFloat(scale)
        return CGRect(x:x-80*s,y:y-9*s,width:160*s,height:144*s)
    }
}
struct SnowToss {
    var from, to: V2
    var time: Float, duration: Float, loft: Float
    var target: Int
    var position: V2 {
        let u = clamp01(time / duration)
        return from + (to - from)*u + V2(0,4*loft*u*(1-u))
    }
}

final class KittenTroupe {
    static var roam = UserDefaults.standard.bool(forKey:"roam") {
        didSet { UserDefaults.standard.set(roam,forKey:"roam") }
    }
    static var count = min(8,max(0,UserDefaults.standard.integer(forKey:"cats"))) {
        didSet { UserDefaults.standard.set(count,forKey:"cats") }
    }
    static var sizing = min(2,max(0,UserDefaults.standard.integer(forKey:"kittenSize"))) {
        didSet { UserDefaults.standard.set(sizing,forKey:"kittenSize") }
    }
    static var play = UserDefaults.standard.bool(forKey:"play") {
        didSet { UserDefaults.standard.set(play,forKey:"play") }
    }
    static var look = max(0,min(11,UserDefaults.standard.integer(forKey:"costumes"))) {
        didSet { UserDefaults.standard.set(look,forKey:"costumes") }
    }
    static var friend = UserDefaults.standard.bool(forKey:"snowFriend") {
        didSet { UserDefaults.standard.set(friend,forKey:"snowFriend") }
    }
    var cats = [Kitten]()
    var friendFrame: CGRect = .zero
    var friendPhase: Int = 0
    var age: Float = 0
    private var dresses=[0,1,2,6,5,3,4,7]
    private var changeAt:Float=10, changeIndex=0
    private var changeBeat:Float = -1
    private func updateClothes(_ dt:Float) {
        guard Self.look==2 else {return}
        if changeBeat<0 {
            if age<changeAt || crossing != nil || plan>0 || toss != nil {return}
            changeBeat=0
        }
        let previous=changeBeat
        changeBeat+=dt
        if previous<0.23 && changeBeat>=0.23 {
            let a=(2*changeIndex + changeIndex/4)%8
            dresses.swapAt(a,(a+1)%8)
        }
        if changeBeat>=0.46 {
            changeBeat = -1; changeIndex=(changeIndex+1)%32;changeAt=age+4.35
        }
    }
    func wardrobe(_ i: Int) -> (outfit:Int, opacity:Float) {
        let mode = Self.look
        if mode == 0 { return (i%3,1) }
        if mode == 11 { return (dresses[i],1) }
        if mode == 2 {
            let a=(2*changeIndex + changeIndex/4)%8
            let changing=changeBeat>=0 && (i==a || i==(a+1)%8)
            return (dresses[i],changing ? min(1,abs(changeBeat-0.23)/0.23):1)
        }
        if mode >= 3 { return ((mode - 3 + i)%8,1) }
        let t = age + Float(i)*4.5
        let wave = Int(t/20)
        let phase = t.truncatingRemainder(dividingBy:20)
        let fade = min(wave == 0 ? 1 : phase*3.1,(20-phase)*3.1,1)
        return (3+(i+3*wave)%5,fade)
    }
    private(set) var toss: SnowToss?
    var requestBall = false
    private var nextBall: Float = 3.7, plan: Float = 0
    private var pitcher = 0, catcher = 0, series = 0
    private var elapsed: Float = 0
    private var nextVisit: Float = 1.2
    private var crossing: Crossing?
    private var tripNumber=0
    var requestLadder=false
    private(set) var ladder:Ladder?
    private(set) var canTravel=false
    private(set) var frame = 0
    var onTop:Int { cats.filter { $0.lane.onDock }.count }
    var climbing:Bool { crossing != nil }
    func reset() {
        cats = []; friendFrame = .zero; age = 0; toss = nil; plan = 0; nextBall = 4.9; series = 0
        ladder=nil; crossing=nil; nextVisit=1.2; tripNumber=0
        requestLadder=false; requestBall=false; canTravel=false
        dresses=[0,1,2,6,5,3,4,7];changeAt=10;changeIndex=0;changeBeat = -1
        frame += 1
    }

    private func beginVisit(_ park:Playground, _ sim:SnowSimulation, _ shelf:SnowLayer) {
        let order:[Walk] = [.west,.topEast,.topWest,.east,.topEast,.west,.east,.topWest]
        let n=onTop
        var best:(Int,Float)?
        for lane in Walk.allCases {
            if park[lane.other].capacity <= cats.filter({$0.lane==lane.other}).count { continue }
            let after=n+(lane.onDock ? -1:1)
            if cats.count >= 3 && (after==0 || after==cats.count) { continue }
            // Leave a companion on both levels if space permits, but on
            // short lanes leave a vacancy so the next cat can also travel.
            let minTop = cats.count >= 5 && park[.topWest].capacity+park[.topEast].capacity >= 3 ? 2:1
            let lower=park[.west].capacity+park[.east].capacity
            let minBottom = cats.count >= 7 && lower>=4 ? 3 : (cats.count>=5 && lower>=3 ? 2:1)
            if cats.count >= 5 && (after < minTop || after > cats.count-minBottom) && n >= minTop && n <= cats.count-minBottom { continue }
            let ends=park.ends(side:lane.side,snow:sim,shelf:shelf)
            let x=lane.onDock ? ends.1.x : ends.0.x
            let preferred=order[tripNumber%order.count]
            for i in cats.indices where cats[i].lane == lane {
                let k=cats[i]
                if (toss != nil || plan > 0) && (i == pitcher || i == catcher) { continue }
                if k.leap<1 || k.hit>0 || k.entry>age {continue}
                var cost=abs(k.point.x-x)
                if lane.onDock != preferred.onDock {cost += 500}
                if lane != preferred {cost += 185}
                if age-k.lastTrip<17 {cost += 600}
                if let ahead=cats.first(where: {$0.lane==lane && abs($0.point.x-x)+1 < abs(k.point.x-x)}) {
                    cost += max(110,170-abs(ahead.point.x-k.point.x))
                }
                if k.doze>0.25 {cost += 240}
                if k.lastTrip < 0 {cost -= 170}
                if best == nil || cost < best!.1 { best=(i,cost) }
            }
        }
        if let id=best?.0 {
            crossing = Crossing(id:id,from:cats[id].lane)
            cats[id].nap=0; cats[id].pause=0; cats[id].nextIdle=max(6,cats[id].nextIdle)
            requestLadder=false
        }
    }

    // The approach and landing are still on the actual snow. The moving paws
    // step on each rung, pausing briefly at the transfer of weight.
    private func cross(_ k:inout Kitten, _ park:Playground, _ sim:SnowSimulation, _ shelf:SnowLayer, _ d:Float) {
        guard var trip=crossing else {return}
        let ends=park.ends(side:trip.side,snow:sim,shelf:shelf)
        let approach=trip.goingUp ? ends.0 : ends.1
        if trip.elapsed<0 {
            let dx=approach.x-k.point.x
            let speed=min(135,max(78,abs(dx)*1.55))
            k.speed = min(abs(dx)/d,speed) * (dx<0 ? -1:1)
            if abs(dx)>0.4 {k.direction=dx<0 ? -1:1}
            k.point.x+=k.speed*d
            let foot=park.feet(k.lane,k.point.x,sim,shelf)
            k.point.y += (foot-k.point.y)*min(1,d*18)
            k.shadow = foot
            k.gait=min(1,abs(k.speed)*0.022)
            k.stridePhase += abs(k.speed)*d/(k.scale*28) * .pi
            k.tilt = sin(k.stridePhase)*0.045
            k.eyes=V2(0.56,trip.goingUp ? 0.42 : -0.55)
            k.routeZ=1
            var jump:Float=0
            for (i,b) in cats.enumerated() where i != trip.id && b.lane == k.lane {
                let u = clamp01(1-abs(k.point.x-b.point.x)/(123*k.scale))
                jump=max(jump,sin(u*Float.pi/2)*118*k.scale)
            }
            k.hop = jump
            k.shadowAlpha=1
            if abs(dx)>speed*d+0.2 {return}
            trip.elapsed=0; trip.low=ends.0; trip.high=ends.1
            trip.rungs=max(5,min(12,Int(round(simd_distance(trip.low,trip.high)/12))))
            k.speed=0; k.gait=0; k.hop=0
        }
        trip.elapsed+=d
        let t=trip.elapsed
        trip.low.x=ends.0.x; trip.high.x=ends.1.x
        trip.low.y += (ends.0.y-trip.low.y)*min(1,8*d)
        trip.high.y += (ends.1.y-trip.high.y)*min(1,8*d)
        let open=clamp01(t/0.39)
        let stage=open*open*(3-2*open)
        let fade=clamp01(1-(t-trip.end-0.24)/0.42)
        ladder=Ladder(low:trip.low,high:trip.high,opacity:min(fade,open*2),rungs:trip.rungs,descending:!trip.goingUp,stage:stage,t:age)
        let u=clamp01((t-0.49)/trip.duration)
        let a=u*Float(trip.rungs)
        let beat=a-floor(a)
        let progress=(floor(a)+beat*beat*(3-2*beat))/Float(trip.rungs)
        let p=trip.goingUp ? progress:1-progress
        let active=min(clamp01((t-0.29)/0.24),clamp01((trip.end+0.21-t)/0.23))
        k.climb=active; k.grip=sin((a-0.5)*Float.pi)
        k.climbFace=trip.goingUp ? 1 : -1
        k.point=trip.low+(trip.high-trip.low)*p
        k.point.x+=trip.side*k.scale*9*active
        k.direction = -trip.side
        k.eyes=V2(0.42,k.climbFace*0.7)
        k.tilt = -k.climbFace*0.12+0.065*k.grip
        k.smile=0.38+0.3*abs(k.grip)
        k.hop=sin(beat*Float.pi)*2.4*active
        k.shadowAlpha=1-active
        k.shadow=k.point.y
        k.routeZ=2
        if t>=trip.end {
            if !trip.planted {
                trip.planted=true; k.lane=trip.from.other
                k.lastTrip=age; k.cap*=0.4
                if sim.modes.contains(.snow) {
                    sim.paw(at:k.point.x,depth:3.7,force:1.2,onDock:k.lane.onDock)
                }
                k.target=k.point.x-trip.side*39
            }
            let v=clamp01((t-trip.end)/0.52)
            let landing=trip.goingUp ? trip.high:trip.low
            let run=park[k.lane]
            let to=run.clamp(landing.x+(trip.goingUp ? -trip.side:trip.side)*(trip.goingUp ? 39*park.scale : 4))
            k.direction = trip.goingUp ? -trip.side:trip.side
            k.point.x=landing.x+(to-landing.x)*v
            k.shadow=park.feet(k.lane,k.point.x,sim,shelf)
            k.point.y=landing.y+(k.shadow-landing.y)*v
            k.hop=sin(v*Float.pi)*10
            k.smile=0.86
            k.tilt=0.08*sin(v*Float.pi)
            k.eyes=V2(0.48,0.06)
        }
        if fade<=0 {
            tripNumber+=1
            k.routeZ=0;k.gait=0;k.climb=0;k.hop=0;k.leapDelay=max(k.leapDelay,2);k.shadowAlpha=1
            k.pause=0.12;k.target=park[k.lane].clamp(k.point.x+k.direction*58)
            ladder=nil;crossing=nil;nextVisit=Float.random(in:5.2...9.8)
        } else {crossing=trip}
    }

    func step(dt: Float, mouse: V2, simulation: SnowSimulation) {
        let snow = simulation.modes.contains(.snow)
        guard (Self.count > 0 || (Self.friend && snow)), let shelf = simulation.dockSnow, shelf.width > 81, shelf.base.y >= 18 else {
            if !cats.isEmpty || !friendFrame.isEmpty { reset() }
            simulation.keepsAwake = Self.count > 0
            return
        }
        simulation.keepsAwake = true
        elapsed += dt
        if elapsed < 1/35.0 { return }
        let d = min(0.07,elapsed); elapsed = 0; frame += 1
        let park=Playground(shelf,screen:simulation.width,snow:snow)
        let scale=park.scale, count=park.initial.count
        var overflow=false
        for lane in Walk.allCases where cats.filter({$0.lane==lane}).count > park[lane].capacity { overflow=true }
        if let trip=crossing, !trip.planted, cats.filter({$0.lane==trip.from.other}).count >= park[trip.from.other].capacity { overflow=true }
        if count != cats.count || overflow {
            reset()
            for i in 0..<count {
                let lane=park.initial[i], run=park[lane]
                let ids=park.initial.indices.filter{park.initial[$0]==lane}
                let place=Float(ids.firstIndex(of:i)!)
                let distance=(run.hi-run.lo+scale*128)/Float(ids.count)
                var k=Kitten(outfit:i)
                k.lane=lane;k.scale=scale
                let home=run.clamp(run.lo-64*scale+(place+0.5)*distance)
                k.point.x=home; k.target=run.clamp(home+(i%2 == 0 ? -1:1)*distance*0.34)
                if !lane.onDock {
                    k.entry=0.14+0.17*Float(i)
                    k.target=home
                    k.point.x=run.clamp(home+lane.side*max(0,min(30,(distance-134*scale)*0.4)))
                }
                k.point.y=park.feet(lane,k.point.x,simulation,shelf)
                k.direction = -lane.side
                k.pause=lane.onDock ? [0.35,1.3,0][i%3] : 0
                k.leapDelay=[1.4,7,9,11,6,9,12,15][i]
                k.waitBlink=Float(i)*0.43+0.5
                k.nextIdle=8+5*Float(i)
                k.life=Float(i)*1.73
                cats.append(k)
            }
        }
        age += d
        canTravel=park.canTravel && count>0
        friendFrame = .zero
        if park.hasFriend {
            let sc=CGFloat(scale)*0.96, x=park.friendX
            let floor=shelf.surface(shelf.clampedIndex(at:x))
            let y=max(shelf.base.y-1,floor-1.7)
            friendFrame=CGRect(x:CGFloat(x)-50*sc,y:CGFloat(y)-5*sc,width:100*sc,height:112*sc)
            let close = abs(mouse.x-x) < 52 && abs(mouse.y-y-25) < 50
            friendPhase = Int((0.5+0.5*sin(age*(close ? 9 : 2.4)))*(close ? 16 : 7))
        }
        guard count > 0 else { return }
        nextVisit-=d
        updateClothes(d)
        if canTravel && crossing == nil && changeBeat<0 && (requestLadder || nextVisit<=0) {
            beginVisit(park,simulation,shelf)
        }
        var slots=Array(repeating:(Float(0),Float(0)),count:count)
        for lane in Walk.allCases {
            var ids=cats.indices.filter{cats[$0].lane==lane && $0 != crossing?.id}
            ids.sort { cats[$0].point.x < cats[$1].point.x }
            let run=park[lane]
            var a=run.lo, b=run.hi
            if let trip=crossing, trip.side==lane.side {
                let outer = lane.onDock ? lane.side : -lane.side
                let free=max(0,b-a-Float(max(0,ids.count-1))*134*scale)
                let keepClear = (lane.onDock ? 143:154)*scale
                if outer<0 {a+=min(free,keepClear)} else {b-=min(free,keepClear)}
            }
            let step=(b-a+134*scale)/Float(max(1,ids.count))
            for (rank,id) in ids.enumerated() {
                let x=a+step*Float(rank)
                slots[id]=(x,max(x,x+step-134*scale))
            }
        }
        if !snow { toss = nil; plan = 0 }
        nextBall -= d
        let available=cats.indices.filter{$0 != crossing?.id}
        if !available.isEmpty && snow && toss == nil && plan <= 0 && (requestBall || (Self.play && nextBall <= 0)) {
            requestBall = false
            pitcher=available[series % available.count]
            catcher=available[(series+1+series/max(1,available.count)%max(1,available.count-1))%available.count]
            series += 1
            plan = 0.62
            cats[pitcher].nap = 0
            cats[catcher].nap = 0
        }
        if plan > 0 {
            plan -= d
            if plan <= 0 {
                let a = cats[pitcher], b = cats[catcher]
                let origin = a.point + V2(a.direction * 33 * scale, a.hop + 35 * scale)
                let goal = b.point + V2(0, b.scale * 54)
                let dx = abs(goal.x - origin.x)
                toss = SnowToss(from:origin,to:goal,time:0,duration:min(1.45,0.68+dx/910),
                                loft:min(123,51+dx*0.086),target:catcher)
                cats[pitcher].throwing = 0.39
                nextBall = Float.random(in:9...16)
            }
        }
        if var ball = toss {
            ball.time += d
            ball.to = cats[ball.target].point + V2(0,cats[ball.target].hop + 54*scale)
            if ball.time >= ball.duration {
                simulation.snowPop(at:ball.to)
                cats[ball.target].hit = 0.8
                cats[ball.target].cap = 1
                cats[ball.target].leapDelay = 0.8
                toss = nil
            } else { toss = ball }
        }
        for i in cats.indices {
            var k = cats[i]
            if i != crossing?.id || k.life<=d { (k.outfit,k.opacity) = wardrobe(i) } else { k.opacity=1 }
            k.scale=scale
            k.opacity *= k.entry>0 ? clamp01((age-k.entry+0.46)/0.42) : 1
            if i==crossing?.id {
                k.life+=d;k.doze=0;k.squint=0;k.blink=0;k.nuzzle=0;k.rear=0;k.alert=0;k.throwing=0
                k.blinkClock=1
                cross(&k,park,simulation,shelf,d)
                cats[i]=k
                continue
            }
            let (lo,hi)=slots[i], step=hi-lo+134*scale
            let delta = mouse - k.point
            let near = Self.play && abs(delta.x) < min(step*0.55,142) && delta.y > 3 && delta.y < 122
            let pet = near && abs(delta.x) < 43*scale && abs(delta.y - 65*scale) < 35*scale
            let busy = (plan > 0 || toss != nil) && (i == pitcher || i == catcher)
            k.life += d; k.hit = max(0,k.hit-d); k.throwing = max(0,k.throwing-d)
            k.pause -= d; k.leapDelay -= d; k.nap -= d; k.nextIdle -= d; k.waitBlink -= d
            if near || busy { k.nap = 0 }
            if k.nextIdle < 0 && !near && !busy && k.leap > 1 {
                k.nap = Float.random(in:3...5.8)
                k.nextIdle = Float.random(in:21...38)
            }
            k.doze += ((k.nap > 0 ? 1 : 0) - k.doze)*min(1,d*6)
            let stopped = busy || pet || k.hit > 0 || k.doze > 0.06 || k.throwing > 0
            let walkMax: Float = [49,39,57,46,51,43,52,40][i] * scale/0.52
            if !stopped && k.pause <= 0 && abs(k.target-k.point.x) < 2.5 {
                k.pause = Float.random(in:1.3...3.5)
                k.target = Float.random(in:lo...hi)
            }
            k.target = min(hi,max(lo,k.target))
            let goal = near ? min(hi,max(lo,mouse.x)) : k.target
            let dist = goal - k.point.x
            let outside = k.point.x < lo || k.point.x > hi
            let desired:Float = outside ? max(-104,min(104,dist*5.5)) : stopped || (!near && k.pause > 0) ? 0 : max(-walkMax,min(walkMax,dist*3.6))
            k.speed += (desired - k.speed)*min(d*10,1)
            let newX=k.point.x+k.speed*d
            k.point.x = park[k.lane].clamp(outside ? newX : min(hi,max(lo,newX)))
            var lookAt = k.point + V2(k.direction*50, 26+26*sin(k.life*1.3))
            if near { lookAt = mouse }
            if busy { lookAt = toss?.position ?? cats[i == pitcher ? catcher : pitcher].point + V2(0,34) }
            var aim = lookAt - k.point - V2(0, k.hop+48*k.scale)
            if !near && !busy && abs(k.speed) > 3 { aim.x = k.speed*2 }
            if abs(aim.x) > 9 { k.direction = aim.x < 0 ? -1 : 1 }
            aim.x *= k.direction
            k.eyes += (aim / max(44,simd_length(aim)) - k.eyes)*min(1,d*9)
            k.nuzzle += ((pet ? 1 : 0) - k.nuzzle)*min(1,d*9)
            k.gait += (abs(k.speed)/walkMax-k.gait)*min(d*15,1)
            let old = k.stridePhase
            k.stridePhase += abs(k.speed)*d/(k.scale*28) * .pi
            if k.stridePhase > .pi*2 { k.stridePhase -= .pi*2 }
            let floor = park.feet(k.lane,k.point.x,simulation,shelf)
            k.point.y += (floor-k.point.y)*min(1,d*15)
            if k.leap > 1 && !stopped && k.leapDelay <= 0 && Self.play {
                k.leap = 0; k.lift = Float.random(in:15...29)
                k.leapDelay = Float.random(in:8...16)
                if snow && k.outfit < 3 && k.cap > 0.41 { simulation.snowPop(at:k.point + V2(0,scale*95)); k.cap = 0 }
            }
            if k.leap < 1 {
                k.leap += d/0.54
                let u = clamp01((k.leap-0.15)/0.85)
                k.hop = k.lift*4*u*(1-u)
                if k.leap >= 1 { k.leap = 2; k.hop = 0; simulation.paw(at:k.point.x,depth:3.8,force:1.3,onDock:k.lane.onDock) }
            } else if cos(k.stridePhase)*cos(old) <= 0 && k.gait > 0.3 {
                if k.outfit != 3 && k.outfit != 4 { simulation.paw(at:k.point.x+3*k.direction,depth:1.05,force:0.28,onDock:k.lane.onDock) }
            }
            if k.waitBlink <= 0 { k.blinkClock = 0; k.waitBlink = Float.random(in:2.1...4.6) }
            k.blinkClock += d
            k.blink = k.blinkClock >= 0.18 ? 0 : sin(k.blinkClock*17.45)
            k.squint = max(k.nuzzle, k.doze, min(1,k.hit*3))
            k.smile = max(k.nuzzle, min(1,k.hop*0.18), k.throwing*2.5)
            k.tilt = 0.06 * sin(k.life*1.64) + k.eyes.y*0.14 + k.nuzzle*0.19 + k.hit*0.4*sin(k.hit*28)
            k.rear = i == pitcher && plan > 0 ? sin(plan/0.62 * .pi) : 0
            k.alert = busy ? 1 : 0
            k.cap = min(1,k.cap + (snow ? simulation.intensity*d*0.049 : -d*0.25))
            k.cap = max(0,k.cap)
            k.shadow = floor
            if let trip=crossing, trip.side==k.lane.side && trip.elapsed>0 {
                let p=trip.goingUp ? trip.high:trip.low
                if abs(p.x-k.point.x)<190 && !busy && !near && k.doze<0.1 {
                    let dir:Float=p.x>k.point.x ? 1 : -1
                    k.direction=dir
                    k.eyes += (V2(0.65, k.lane.onDock ? -0.49:0.58)-k.eyes)*min(1,d*10)
                }
            }
            cats[i] = k
        }
    }
}
