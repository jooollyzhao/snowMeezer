#if DIAGNOSTICS
import AppKit
enum JourneyTests {
    static func run() {
        Preferences.registerDefaults()
        let mouse=V2(-1000,-1000)
        var frames=0
        for (screen,span): (Int,Int) in [(1620,1036),(1280,1110),(960,560),(1200,268),(1200,1184)] {
            for n in 0...8 {
                let sim=SnowSimulation(width:Float(screen),height:800,intensity:0.5)
                KittenTroupe.count=n; KittenTroupe.friend=true; KittenTroupe.roam=true; KittenTroupe.look=2
                KittenTroupe.sizing=1
                let tr=sim.kittens
                let dock=WindowSurface(id:1,frame:CGRect(x:(screen-span)/2,y:5,width:span,height:59),blockers:[],cover:[],cornerRadius:22,cornerExponent:2.5,isDock:true,sweeps:false)
                sim.updateWindows([dock],interval:1/30)
                sim.freshCoat()
                var ups=0, downs=0, previous=0, first=0
                for i in 0..<1400 {
                    if i%180==35 {tr.requestLadder=true}
                    if i%247==129 {tr.requestBall=true}
                    tr.step(dt:1/30,mouse:mouse,simulation:sim)
                    frames+=1
                    if i==0 {first=tr.onTop}
                    if i>0 && tr.onTop>previous {ups+=1}
                    if i>0 && tr.onTop<previous {downs+=1}
                    previous=tr.onTop
                    if screen==1620 || screen==960 {precondition(tr.cats.count==n)}
                    if screen==1620 && n>=5 {precondition((2...(n-2)).contains(tr.onTop))}
                    if n==0 {precondition(tr.cats.isEmpty)}
                    precondition(tr.cats.count<=n)
                    precondition(Set(tr.cats.map{$0.outfit}).count == tr.cats.count)
                    if tr.ladder != nil {precondition(tr.cats.contains(where:{$0.routeZ>0}))}
                    for k in tr.cats {
                        precondition(k.point.x>=0 && k.point.x<=Float(screen) && k.point.y.isFinite)
                        precondition((0...7).contains(k.outfit))
                        if k.routeZ == 0 && !k.lane.onDock {
                            precondition(k.point.x<Float(dock.frame.minX) || k.point.x>Float(dock.frame.maxX))
                        }
                    }
                }
                if n>0 && tr.canTravel {
                    print(screen,span,n,first,"->",tr.onTop, "up",ups,"down",downs)
                    precondition(ups>0 && downs>0)
                }
                sim.updateWindows([],interval:1/30)
                tr.step(dt:1/30,mouse:mouse,simulation:sim)
                precondition(tr.cats.isEmpty && tr.ladder==nil)
            }
        }
        print("Journey checks",frames)
    }
}
#endif
