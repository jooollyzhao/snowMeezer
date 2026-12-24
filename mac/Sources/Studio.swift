// 角色原画署名 @Jemua就是芥末啦（小红书号 4970096268）。角色造型据原画改绘。
// See Resources/NOTICES.txt for illustration and code credits.
#if DIAGNOSTICS
import AppKit
import MetalKit

// A synthetic desktop. Only the overlay uses the app's live simulator and renderer.
enum Studio {
    static let width=960, height=480, scale=2
    static let dock = CGRect(x:200,y:6,width:560,height:58)
    static func scenery() -> CGImage {
        let c=KittenArt.canvas(width*scale,height*scale),pen=Ink(c:c)
        c.scaleBy(x:2,y:2)
        let grad = CGGradient(colorsSpace:KittenArt.space,colors:[pen.color(0x293d68),pen.color(0x7396bc),pen.color(0xf9c3b6)] as CFArray,locations:[0,0.56,1])!
        let canvas=CGRect(x:0,y:0,width:width,height:height)
        c.drawLinearGradient(grad,start:CGPoint(x:540,y:480),end:CGPoint(x:418,y:83),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
        let moon = CGPoint(x:610,y:410)
        let halo = CGGradient(colorsSpace:KittenArt.space,colors:[pen.color(0xffedd6,0.24),pen.color(0xfff1e2,0)] as CFArray, locations:nil)!
        c.drawRadialGradient(halo,startCenter:moon,startRadius:22,endCenter:moon,endRadius:88,options:[])
        pen.oval(0xffecd3,moon.x,moon.y,53,53)
        var rng:UInt64=23
        func random() -> CGFloat {
            rng = rng &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat(rng >> 40)/16777216
        }
        for _ in 0..<148 {
            let x=random()*960,y=215+265*random()
            c.setFillColor(pen.color(0xfdf7e4,0.14+random()*0.35))
            let r=0.4+random()*1.1
            c.fillEllipse(in:CGRect(x:x,y:y,width:r,height:r))
        }
        pen.patch(0x8c94af,[-1,-1,-23,128,-16,254,0,282,75,266,130,124,283,211,350,256,430,145,542,218,708,320,727,237,969,331,974,-3],nil)
        pen.patch(0x617fa0,[-2,-1,-42,265,-8,220,-3,214,222,267,312,132,393,168,576,229,698,136,968,270,968,-8],nil)
        for j in 0..<3 {
            let col=[0x415f80,0x2e496b,0x1b334f][j]
            let low=CGFloat(128-j*47)
            var last:CGFloat = 0
            for x in stride(from:CGFloat(-14),to:982,by:2) {
                let a = x*0.008+CGFloat(j)*2.4
                let y = low + 26*sin(a) + 8*sin(3*a) + (x-480)*(x-480)*0.00034
                c.setFillColor(pen.color(col));c.fill(CGRect(x:x,y:0,width:2.2,height:y))
                if x-last < 3+random()*CGFloat(j+1)*4 {continue}
                last=x
                let h=10+(0.55+random())*(13+CGFloat(j)*9)
                let w=h*(0.11+0.07*random())
                for l in 0..<4 {
                    let tip=y+h*(1-CGFloat(l)*0.18)
                    let reach=w*(0.48+CGFloat(l)*0.19)
                    c.beginPath();c.move(to:CGPoint(x:x,y:tip))
                    c.addLine(to:CGPoint(x:x-reach,y:tip-0.49*h))
                    c.addLine(to:CGPoint(x:x+reach,y:tip-0.47*h));c.closePath();c.fillPath()
                }
            }
        }
        for _ in 0..<45 {
            let x=random()*960, y=95+random()*18+sin(x*0.04)*10
            c.setFillColor(pen.color(0xffc47c,random()*0.8))
            c.fillEllipse(in:CGRect(x:x,y:y,width:2.6,height:1.7))
        }
        c.saveGState();c.addRect(canvas);c.clip()
        let path=CGPath(roundedRect:dock,cornerWidth:24,cornerHeight:24,transform:nil)
        c.addPath(path);c.setFillColor(pen.color(0xc6dbef,0.45)); c.setStrokeColor(pen.color(0xe3f5ff,0.62)); c.drawPath(using:.fillStroke)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext:c,flipped:false)
        let apps = ["Finder","Messages","Maps","Photos","Calendar","Notes","Reminders","Clock","Books","App Store","System Settings","snowMeezer"]
        for (i,app) in apps.enumerated() {
            let icon = i==11 ? NSImage(contentsOf: Bundle.main.url(forResource:"AppIcon",withExtension:"icns")!)! : NSWorkspace.shared.icon(forFile:i==0 ? "/System/Library/CoreServices/Finder.app" : "/System/Applications/"+app+".app")
            icon.size=NSSize(width:72,height:72)
            let x=210+CGFloat(i)*45.0
            icon.draw(in:CGRect(x:x,y:12,width:46,height:46))
            if [0,3,7,11].contains(i) { pen.oval(0xdbedfc,x+23,10.5,3.3,3.3) }
        }
        NSGraphicsContext.restoreGraphicsState()
        c.restoreGState()
        return c.makeImage()!
    }
    static func widget(_ c:CGContext, _ rect:CGRect, _ clock:Bool) {
        c.saveGState(); c.translateBy(x:rect.minX,y:rect.minY)
        let pen=Ink(c:c)
        let p=CGPath(roundedRect:CGRect(origin:.zero,size:rect.size),cornerWidth:20,cornerHeight:20,transform:nil)
        c.saveGState();c.setShadow(offset:CGSize(width:0,height:-6),blur:14,color:pen.color(0x17233c,0.22))
        c.addPath(p);c.setFillColor(pen.color(0x162c49,0.84));c.setStrokeColor(pen.color(0xe1eeff,0.36));c.setLineWidth(0.7);c.drawPath(using:.fillStroke);c.restoreGState()
        NSGraphicsContext.saveGraphicsState();NSGraphicsContext.current = NSGraphicsContext(cgContext:c,flipped:false)
        for (i,color) in [0xff756d,0xffc653,0x64d493].enumerated() {
            pen.oval(color,16+CGFloat(i)*13,rect.height-15,8.5,8.5)
        }
        if clock {
            pen.layer(rect.width/2,rect.height*0.454) {
                for j in 0..<60 {
                    pen.layer(0,0,CGFloat(j)*CGFloat.pi/30) {
                        let major=j%5==0
                        pen.mark(major ? 0xfff2df:0x7792a7,major ? 2.2:0.85,[0,major ? 46:50,0,53])
                    }
                }
                c.setLineCap(.round)
                pen.mark(0xfff8ef,4.4,[0,0,-23,15])
                pen.mark(0xf7f7ef,2.8,[0,0,32,22])
                pen.mark(0xfd9a78,1.5,[-4,7,21,-37])
                pen.oval(0xffb77f,0,0,6,6)
            }
        } else {
            func label(_ v:String, _ x:CGFloat, _ y:CGFloat, _ pt:CGFloat,_ col:Int) {
                let a = NSAttributedString(string:v,attributes:[.font:NSFont.systemFont(ofSize:pt,weight:pt>14 ? .medium:.regular),.foregroundColor:NSColor(cgColor:pen.color(col))!])
                a.draw(at:CGPoint(x:x-a.size().width/2,y:y-a.size().height/2))
            }
            label("12 月",51,110,16,0xffb198)
            label("24",52,73,47,0xfff7ee)
            label("星期四",51,34,12,0xcad7e7)
            let dayNames = ["一","二","三","四","五","六","日"]
            for (i,t) in dayNames.enumerated() { label(t,105+CGFloat(i)*21,122,10,0xc0cde0) }
            for day in 1...31 {
                let x = 105+CGFloat(day%7)*21,y = 100-CGFloat(day/7)*19
                if day == 24 {pen.oval(0xe47061,x,y,19,19)}
                label(String(day),x,y,11,day%7>4 ? 0xb5c5da:0xfffaf0)
            }
        }
        NSGraphicsContext.restoreGraphicsState()
        c.restoreGState()
    }
}
#endif
#if DIAGNOSTICS
extension Studio {
    static func preview(movie: Bool) throws {
        Preferences.registerDefaults()
        KittenTroupe.count=6;KittenTroupe.roam=true;KittenTroupe.look=11;KittenTroupe.friend=true;KittenTroupe.sizing=2;KittenTroupe.play=true
        let device = MTLCreateSystemDefaultDevice()!, queue=device.makeCommandQueue()!
        let sim=SnowSimulation(width:Float(width),height:Float(height),intensity:0.64)
        let renderer = try Renderer(device:device,pixelFormat:.bgra8Unorm,simulation:sim)
        let w=width*scale,h=height*scale
        let desc=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm,width:w,height:h,mipmapped:false)
        desc.usage = [.renderTarget,.shaderRead];desc.storageMode = .shared
        let tex=device.makeTexture(descriptor:desc)!
        let pass=MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture=tex;pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        pass.colorAttachments[0].clearColor=MTLClearColorMake(0,0,0,0)
        let background=scenery()
        func shelf(_ id:UInt32,_ r:CGRect,_ dock:Bool=false)->WindowSurface {
            WindowSurface(id:id,frame:r,blockers:[],cover:[],cornerRadius:dock ? 24:20,cornerExponent:2.5,isDock:dock,sweeps:false)
        }
        func ease(_ u:Double) -> Double { let x=min(1,max(u,0));return x*x*(3-2*x) }
        sim.thaws=true; sim.startWinter()
        let off = V2(-1000,-1000)
        var tip = off
        let count = 540
        var seenUp=false,seenDown=false,seenBall=false, landedUp=false,landedDown=false
        let samples=[20,45,57,72,87,107,141,176,202,223,244,270,297,333,365,401,460,516]
        for j in 0..<count {
            autoreleasepool {
                let t=Double(j)/30
                let progress=ease((t-1.76)/0.79)
                let a=CGRect(x:129+193*progress,y:205+22*sin(progress*Double.pi),width:256,height:158)
                let b=CGRect(x:680,y:242,width:160,height:154)
                var surfaces=[shelf(1,dock,true),shelf(2,a)]
                if t < 6.6 {surfaces.append(shelf(3,b))}
                sim.updateWindows(surfaces,interval:1/30)
                if j == 0 { sim.freshCoat() }
                if j==160 || j==320 || j==451 {sim.kittens.requestLadder=true}
                if j==370 {sim.kittens.requestBall=true}
                if t > 1.45 && t < 2.9 { tip = V2(Float(a.midX),Float(a.maxY-14)) }
                else if t > 5.52 && t < 6.25 { tip=V2(693+Float((t-5.52)*188),Float(b.maxY+12)) }
                else if t > 6.28 && t < 6.63 { tip=V2(696,381) }
                else if t > 9.1 && t < 10.6, let cat=sim.kittens.cats.first {tip=cat.point + V2(0,55*cat.scale)}
                else {tip=off}
                _ = sim.step(dt:1/30,cursor:tip)
                if sim.kittens.toss != nil { seenBall=true }
                if let ladder=sim.kittens.ladder {
                    if ladder.descending {seenDown=true} else {seenUp=true}
                }
                if sim.kittens.onTop>3 {landedUp=true}
                if landedUp && sim.kittens.onTop<=3 {landedDown=true}
                if j == 200 { precondition(sim.windowSnow.count == 1) }
                precondition(sim.kittens.cats.count==6 && (2...4).contains(sim.kittens.onTop))
                precondition(sim.kittens.cats.allSatisfy { $0.point.x >= 0 && $0.point.x <= Float(width) && $0.point.y.isFinite })
                guard movie || samples.contains(j) else {return}
                let buffer=queue.makeCommandBuffer()!
                renderer.encode(into:buffer,pass:pass,scale:Float(scale),time:Float(t))
                buffer.commit();buffer.waitUntilCompleted()
                precondition(buffer.status == .completed)
                let c=KittenArt.canvas(w,h), winter=KittenArt.canvas(w,h)
                tex.getBytes(winter.data!,bytesPerRow:w*4,from:MTLRegionMake2D(0,0,w,h),mipmapLevel:0)
                c.scaleBy(x:CGFloat(scale),y:CGFloat(scale))
                let all=CGRect(x:0,y:0,width:width,height:height)
                c.draw(background,in:all)
                widget(c,a,false)
                if t<6.6 {widget(c,b,true)}
                c.draw(winter.makeImage()!,in:all)
                KittenArt.draw(sim.kittens,in:c)
                if tip.x >= 0 {
                    let p = Ink(c:c)
                    p.layer(CGFloat(tip.x),CGFloat(tip.y),0,1,-1) {
                        c.setLineJoin(.round)
                        let path=CGMutablePath()
                        path.addLines(between:[.zero,CGPoint(x:0,y:17),CGPoint(x:4.2,y:13),CGPoint(x:7.6,y:20),CGPoint(x:10,y:19),CGPoint(x:7,y:12),CGPoint(x:13.2,y:12)])
                        path.closeSubpath();p.paint(path,0x171921,0xffffff,1.5)
                    }
                }
                if samples.contains(j) {TestRender.png(c.makeImage()!,"frame-\(j).png")}
                if movie { FileHandle.standardOutput.write(Data(bytesNoCopy:c.data!,count:w*h*4,deallocator:.none)) }
            }
        }
        precondition(seenUp && seenDown && landedUp && landedDown && seenBall)
        FileHandle.standardError.write(Data("Preview verified 6 cats, ascent, descent, landing and snowball\n".utf8))
    }
    static func costumes() {
        let c=KittenArt.canvas(1800,856),pen=Ink(c:c)
        c.setFillColor(pen.color(0xf9f3ea));c.fill(CGRect(x:0,y:0,width:1800,height:856))
        for j in 0..<8 {
            let centerX = j < 3 ? 360 * (j + 1) : 360 * (j - 3) + 180
            var k=Kitten(outfit:j)
            k.tilt = [-0.05,-0.36,0.18,-0.12,0.1,-0.1,0.14,0][j]
            k.eyes=V2(j==1 ? 0:0.28,j==6 ? -0.64:0.12)
            k.smile=j==0 || j==3 ? 1:0
            k.squint = j==2 ? 1:0
            c.draw(KittenArt.image(k,resolution:3),in:CGRect(x:centerX-194,y:(j<=2 ? 484:87),width:388,height:349))
        }
        c.draw(KittenArt.friends[15],in:CGRect(x:1307.5,y:482,width:265,height:297))
        NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current=NSGraphicsContext(cgContext:c,flipped:false)
        for (i,name) in ["蓝围巾","圣诞帽","小驯鹿","蓝围巾雪人","扫帚小巫师","小幽灵","骷髅装","吸血鬼","沙漏小死神"].enumerated() {
            let a=NSAttributedString(string:name,attributes:[.font:NSFont.systemFont(ofSize:26,weight:.medium),.foregroundColor:NSColor(cgColor:pen.color(0x62473d))!])
            let centerX = i < 4 ? 360 * (i + 1) : 360 * (i - 4) + 180
            a.draw(at:.init(x:CGFloat(centerX)-a.size().width/2,y:i<4 ? 420:28))
        }
        NSGraphicsContext.restoreGraphicsState()
        TestRender.png(c.makeImage()!,"characters.png")
    }
}
#endif
