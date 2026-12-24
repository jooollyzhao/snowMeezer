// 角色原画署名 @Jemua就是芥末啦（小红书号 4970096268）。角色造型据原画改绘。
// See Resources/NOTICES.txt for illustration and code credits.
import AppKit

// The procedural drawing follows the credited illustrations. Positions are
// in the rig's own points. In local space the soles sit at y=0 and up is negative.
struct Ink {
    let c: CGContext
    let line = 0x352527, cream = 0xfce7d8, chocolate = 0x715248, dark = 0x473037
    let rose = 0xf09587, white = 0xfffefa, blue = 0x759adf, navy = 0x394979
    let scarlet = 0xd83338, wine = 0x701f2a, sand = 0xbc885e, gold = 0xffc16a
    let mint = 0x538a74, green = 0x254e47, pale = 0xd9eaff

    func color(_ v:Int, _ alpha:CGFloat = 1) -> CGColor {
        CGColor(srgbRed:CGFloat(v >> 16)/255,green:CGFloat((v >> 8)&255)/255,blue:CGFloat(v&255)/255,alpha:alpha)
    }
    func layer(_ x:CGFloat = 0,_ y:CGFloat = 0,_ rot:CGFloat = 0,_ sx:CGFloat = 1,_ sy:CGFloat = 1,_ draw:()->Void) {
        c.saveGState(); c.translateBy(x:x,y:y); c.rotate(by:rot); c.scaleBy(x:sx,y:sy); draw(); c.restoreGState()
    }
    func curve(_ v:[CGFloat]) -> CGMutablePath {
        let p=CGMutablePath()
        p.move(to: .init(x:v[0],y:v[1]))
        var i = 2
        while i+5 < v.count {
            p.addCurve(to: .init(x:v[i+4],y:v[i+5]),control1:.init(x:v[i],y:v[i+1]),control2:.init(x:v[i+2],y:v[i+3]))
            i += 6
        }
        if i+1 < v.count { p.addLine(to:.init(x:v[i],y:v[i+1])) }
        return p
    }
    func paint(_ p:CGPath,_ fill:Int?,_ stroke:Int?,_ thickness:CGFloat) {
        c.addPath(p)
        if let fill { c.setFillColor(color(fill)) }
        if let stroke { c.setStrokeColor(color(stroke)); c.setLineWidth(thickness) }
        c.drawPath(using: fill == nil ? .stroke : stroke == nil ? .fill : .fillStroke)
    }
    func patch(_ fill:Int,_ v:[CGFloat],_ ink:Int? = 0x352527,_ width:CGFloat = 2.25) {
        let p=curve(v);p.closeSubpath();paint(p,fill,ink,width)
    }
    func mark(_ ink:Int,_ w:CGFloat,_ v:[CGFloat]) { paint(curve(v),nil,ink,w) }
    func oval(_ fill:Int,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ stroke:Int?=nil,_ width:CGFloat=2.1) {
        paint(CGPath(ellipseIn:CGRect(x:x-w/2,y:y-h/2,width:w,height:h), transform:nil),fill,stroke,width)
    }

    func draw(_ k: Kitten) {
        c.setLineCap(.round); c.setLineJoin(.round)
        let t = CGFloat(k.life), nap = CGFloat(k.doze), pace = CGFloat(k.gait)
        let swing = sin(CGFloat(k.stridePhase)) * pace
        let spring = min(1,CGFloat(k.hop)*0.075)
        let bob = abs(swing)*3.3 + sin(t*3)*1.05
        let crouch = CGFloat(k.rear)*5 + (k.leap < 0.15 ? 4 : 0) + CGFloat(k.nuzzle)*2
        if k.climb > 0.09 { climbPose(k);return }
        if k.outfit >= 3 {
            costume(k)
            return
        }
        let coat = [cream,scarlet,sand][k.outfit]
        let seam = [line,wine,dark][k.outfit]
        let foot = k.outfit == 0 ? 0xef9f50 : chocolate
        let roll = cos(t*2.9)*0.23 + CGFloat(k.gait)*0.26
        let flying = k.throwing > 0 ? sin(CGFloat(k.throwing)*8) : 0
        let at = -bob + crouch
        layer(0,0,0,CGFloat(k.direction),1) {
            // The brush of the tail is two curves following a joint at the rump.
            layer(-19-2*nap, -12 + at*0.55, roll-0.42*nap) {
                let bend = 4.5 * sin(t*3.8+1)
                let tail:[CGFloat] = [2,0, -19,6,-24,-8,-21,-14+bend, -19,-21+bend,-11,-16+bend,-15,-12+bend]
                mark(line,11,tail);mark(chocolate,6.8,tail)
                mark(0x946c58,1.35,[-22,-11+bend,-22,-14+bend,-21,-18+bend,-17,-17+bend])
            }
            if k.outfit == 1 {
                layer(-29,-19+at*0.7,swing*0.085) {
                    patch(0xa26b43,[10,-15, -13,-28,-33,-9,-27,7, -23,20,0,15,12,9, 20,4,18,-8,10,-15],0x552f2b)
                    mark(0x76432c,2,[-20,3,-17,7]);mark(0x76432c,2,[-17,3,-21,8])
                    mark(0xcf9356,3,[-20,-9,-18,-13,-13,-15,-10,-15])
                }
            }
            // Far foot, torso, near foot. The ankles move independently of the head.
            for side:CGFloat in [-1,1] {
                let lift = 8 * max(0,-side*swing) + spring*3
                let x = side*13 + side*swing*7
                layer(x,-5-lift,side*swing*0.32) {
                    oval(foot,0,0,14,10,line,2)
                    if k.outfit == 1 { oval(white,-1,-4,15,5,0xd6c1bc,1) }
                }
            }
            layer(-3-nap*8, -17+at*0.4+nap*3,0,1+nap*0.31,1-nap*0.19) {
                patch(coat,[-25,-13, -33,8,-22,14,-2,14, 17,16,29,7,23,-11, 19,-30,-15,-32,-25,-13],seam)
                oval(cream,3,1,29,21)
                if k.outfit == 1 {
                    oval(wine,5,8,3,3)
                    mark(white,4.4,[-15,-4,-17,1,-14,8,-10,9])
                    mark(white,4.4,[15,-4,17,1,15,7,12,9])
                }
            }
            let neck = -27+at+nap*10
            if k.outfit != 1 {
                let wool = k.outfit == 0 ? blue : mint
                let edge = k.outfit == 0 ? navy : green
                layer(-21,neck+2,0.1*sin(t*4)+pace*0.3) {
                    patch(wool,[3,0, -12,3,-28,-11,-37,-6, -36,-3,-35,0,-37,4, -30,2,-26,8,-20,7, -14,7,-6,12,4,7],edge,1.7)
                    for j:CGFloat in [-5,-1,3] { mark(edge,1.7,[-37,j,-41,j-1]) }
                    mark(k.outfit == 0 ? 0xb6d2fc : gold,2,[-32,-6,-32,1])
                }
                patch(wool,[-27,neck-5, -37,neck+6,-21,neck+11,-8,neck+10, 6,neck+12,29,neck+10,26,neck+3, 28,neck-10,-15,neck-13,-27,neck-5],edge,2)
                mark(k.outfit == 0 ? 0xadc8fc : 0x95c2a0,1.8,[-20,neck+6,-6,neck+9,11,neck+9,19,neck+5])
            }
            for side:CGFloat in [-1,1] {
                let ax = side*20
                let lift = side > 0 ? 15*flying + 7*CGFloat(k.rear) + spring*5 + 9*CGFloat(k.nuzzle) : 5*spring
                let dx = 6*swing*side + (side > 0 ? 12*flying : 0)
                let py = -10-abs(swing)*3-lift + nap*4
                mark(seam,13,[ax,-22+at*0.5,ax+dx,py])
                mark(coat,9,[ax,-22+at*0.5,ax+dx,py])
                if k.outfit == 1 { oval(white,ax+dx,py-5,14,7,0xcbafa6,1.05) }
                oval(foot,ax+dx,py,12,12,line,1.9)
                if k.outfit == 0 { mark(0xffc677,1.6,[ax+dx-3,py-2,ax+dx-2,py+1]) }
            }
            // The face has its own centre of rotation and eye direction.
            layer(3+nap*10, -53+at+nap*21, CGFloat(k.tilt) + 0.31*nap - 0.055*swing - 0.12*CGFloat(k.rear)) {
                head(k)
            }
            if k.rear > 0.07 {
                let h = CGFloat(k.rear)
                oval(0xf5faff,31,-16-12*h,19*h,18*h,0x9db9d1,1.3)
                oval(white,29,-19-12*h,9*h,6*h)
                oval(foot,24,-14-7*h,12,11,line,2)
            }
            if k.nuzzle > 0.09 {
                layer(44,-81-8*CGFloat(k.nuzzle),0.3,CGFloat(k.nuzzle),CGFloat(k.nuzzle)) {
                    patch(0xff7076,[0,6,-20,-7,-4,-14,0,-7,4,-15,19,-6,0,6],0xffeee4,1.7)
                }
            }
        }
    }

    func head(_ k:Kitten) {
        let deer = k.outfit == 2
        let red = k.outfit == 1
        let t = CGFloat(k.life)
        let wiggle = 0.13 * pow(max(0,sin(t*3.12)),12)
        if deer { antlers(k) }
        for side:CGFloat in [-1,1] {
            layer(side*30,-21,side*wiggle,side,1) {
                patch(deer ? sand : chocolate,[-13,-3, -9,-8,-1,-18,6,-18, 10,-17,13,-6,12,11, 3,6,-5,2,-13,-3],line)
                patch(deer ? cream : rose,[-2,-6,2,-9,4,-12,6,-12,7,-8,8,-3,8,3],dark,1.65)
            }
        }
        let face:[CGFloat] = [-42,-15,-35,-28,-19,-32,-3,-31, 18,-33,34,-27,42,-14, 52,1,51,15,37,24, 22,33,-16,34,-34,27, -52,21,-55,2,-42,-15]
        patch(deer ? sand : cream,face,line,2.45)
        if deer {
            patch(cream,[-41,2,-38,-16,-20,-21,0,-21,22,-21,42,-12,42,6,42,24,21,27,0,27,-26,28,-45,22,-41,2],0x774633,2)
            oval(0xb92e29,0,-27,16,10,wine,1.6)
            oval(0xff7960,-2,-29,6,2.8)
            for s:CGFloat in [-1,1] { oval(line,14*s,-26,2.7,3.6) }
        } else {
            mark(0xc08d77,0.9,[-38,19,-35,21])
            mark(0xc08d77,1.1,[-34,20,-32,22])
            mark(0xeecdb7,2.1,[-39,21,-28,29,-7,29,4,29])
            for s:CGFloat in [-1,1] {
                mark(line,1.6,[s*43,-12,s*46,-14])
                mark(line,1.55,[s*44,-9,s*48,-10])
            }
        }
        if k.outfit == 7 { reaperHood() }
        if red { santa(k) }
        if k.outfit == 0 { winter(k) }
        if k.outfit == 3 { witchHat(k) }
        layer(CGFloat(k.eyes.x)*2.3, deer ? 4 : 2,0,deer ? 0.88 : 1,deer ? 0.88 : 1) {
            faceFeatures(k)
        }
        if !deer && k.outfit != 6 && k.outfit != 7 {
            layer(-4,red ? -25 : (k.outfit >= 3 ? -31 : -22),0.1) {
                patch(cream,[-2,4,-4,1,-1,-2,1,-2,-8,-1,-4,-11,3,-9,9,-8,11,-3,6,-2,13,-2,8,5,4,4],line,1.95)
                mark(cream,2.5,[-1,4,3,5])
            }
        }
        if k.cap > 0.04 && k.outfit < 3 {
            let a = CGFloat(k.cap)
            layer(0,deer ? -32 : red ? -46 : -51,0,0.45+0.55*a,a) {
                patch(0xfafcff,[-19,3,-17,-4,-11,-2,-10,-5,-5,-11,0,-6,4,-8,14,-9,17,-3,19,2,13,0,16,7,11,5,7,1,1,4,-5,2,-13,1,-18,7,-19,3],0xbecfe4,1.3)
            }
        }
    }
    func faceFeatures(_ k:Kitten) {
        let blink = CGFloat(max(k.blink,k.squint))
        let nuzzle = CGFloat(k.nuzzle)
        let asleep = CGFloat(k.doze)
        let y:CGFloat = 1 - CGFloat(k.eyes.y)*1.55
        let mask = 0x705045
        // Soft pencil overspill at the edges of the seal-point mask.
        c.saveGState()
        c.setShadow(offset:.zero,blur:2.8,color:color(mask,0.7))
        oval(mask,0,0,22.6,37.5)
        c.restoreGState()
        mark(0x866153,0.9,[-9,-12,-7,-17,-2,-19,0,-18])
        for s:CGFloat in [-1,1] {
            let r = 1 - blink*0.75
            c.saveGState()
            c.setShadow(offset:.zero,blur:2.7,color:color(mask,0.64))
            if blink > 0.78 {
                let arch:CGFloat = asleep > 0.5 ? 6 : -7
                mark(mask,9.7,[7*s,y+3,13*s,y+arch,24*s,y+arch,30*s,y+3])
            } else {
                oval(mask,21*s,y+3,28,25*r)
            }
            c.restoreGState()
        }
        // Keep the muzzle entirely below the eye whites, irises and eyelids.
        let smile = CGFloat(k.smile)*(1-nuzzle)
        if smile > 0.03 {
            layer(1,14,0,1,smile) {
                patch(0xd84e62,[-5,0,-5,13,1,14,7,0],line,2.3)
            }
        }
        patch(mask,[-7,7,-10,10,-13,13,-10,17,-6,22,-1,17,0,14,3,18,8,20,11,16,14,12,9,9,7,7],nil)
        mark(line,2.3,[-10,12,-14,18,-6,23,0,15,6,23,14,18,10,12])
        // The fangs follow the muzzle as the gaze changes. As with the smile,
        // they cannot draw across the lower edge of the eyes.
        if k.outfit == 6 || k.outfit == 7 {
            for side:CGFloat in [-1,1] {
                patch(white,[side*4,18,side*5,18,side*7,18,side*8,17,side*7,24],line,1.18)
            }
        }
        for s:CGFloat in [-1,1] {
            if blink > 0.78 {
                let arch:CGFloat = asleep > 0.5 ? 6 : -7
                mark(0x231921,3.6,[8*s,y+3,13*s,y+arch,24*s,y+arch,30*s,y+3])
            } else {
                layer(18.35*s,y,-s*0.08,1,1-blink*0.96) {
                    let eye = CGPath(ellipseIn:CGRect(x:-12.85,y:-18.25,width:25.7,height:36.5),transform:nil)
                    paint(eye,k.outfit == 6 || k.outfit == 7 ? 0xc8bde5 : white,nil,0)
                    c.saveGState(); c.addPath(eye); c.clip()
                    let px = -s*3.6 + CGFloat(k.eyes.x)*2.5
                    let py = 1.3-CGFloat(k.eyes.y)*3.7
                    oval(0x151216,px,py,19.8,32.9)
                    if k.alert > 0 || k.hop > 2 { oval(white,px-2.8,py-8.8,3.7,4.1) }
                    c.restoreGState()
                    paint(eye,nil,0x281923,2.15)
                    if k.outfit == 7 {
                        patch(0x766781,[-14,-19, -1,-23,9,-22,14,-19, 14,-14,8,-11,0,-11,-5,-11,-14,-14,-14,-19],nil)
                        mark(line,2.8,[-13,-16,0,-11,11,-14,13,-16])
                    }
                }
            }
            if blink > 0.78 && asleep < 0.5 {
                mark(0xf39a87,1.8,[s*28,11,s*30,8])
                mark(0xf39a87,1.8,[s*32,11,s*34,8])
            }
        }
        if asleep > 0.7 {
            let size = 2.8 + 1.4*sin(CGFloat(k.life)*2.5)
            oval(0xbee2f0,6,20,size,1.6*size,0x6395b6,1.1)
        }
    }

    func antlers(_ k:Kitten) {
        for side:CGFloat in [-1,1] {
            layer(side*27,-27,0.13*side+0.06*sin(CGFloat(k.life)*3),side,1) {
                let horn:[CGFloat] = [-4,0,-7,-8,-15,-18,-9,-21,-5,-23,-3,-20,0,-14,1,-22,3,-34,11,-32,21,-29,13,-8,3,0]
                patch(0xffda85,horn,0x855035,2.1)
                mark(0xffefbb,2,[7,-22,8,-27,10,-29,12,-27])
            }
        }
    }
    func santa(_ k:Kitten) {
        let swing = sin(CGFloat(k.life)*3)*3.3 + CGFloat(k.hop)*0.19
        patch(scarlet,[-38,-16,-51,-7,-54,-4,-53,0, -68,-23,-40,-48,-15,-49, 0,-53,13,-46,23,-34, 1,-41,-27,-29,-38,-16],wine,2.7)
        mark(0xfa6554,2.4,[-46,-31,-37,-41,-19,-47,-10,-46])
        mark(0x9d2934,2.2,[-49,-5,-51,-12,-51,-21,-44,-27])
        layer(-54+swing,-2,0) {
            oval(white,0,0,16,15,0xab8180,1.7);oval(white,2,-4,11,9)
        }
        patch(white,[-45,-9,-49,-15,-43,-22,-40,-22,-40,-27,-35,-31,-30,-31,-26,-37,-18,-35,-12,-39,-5,-42,0,-40,6,-40,13,-41,17,-40,19,-38,29,-39,33,-30,28,-26,24,-23,21,-27,16,-26,8,-28,-2,-23,-7,-24,-18,-22,-21,-18,-27,-18,-37,-17,-37,-6,-45,-9],0xb58d85,1.8)
        mark(0xe0dbe3,2.1,[-41,-12,-28,-24,-10,-28,6,-28])
    }
    func winter(_ k:Kitten) {
        let swing = sin(CGFloat(k.life)*4)*2.2
        oval(white,-8+swing,-54,21,17,navy,2)
        oval(0xe1efff,-10+swing,-51,17,10)
        patch(0x8ba5ea,[-45,-12,-44,-33,-37,-45,-23,-46,-19,-53,-3,-54,2,-49,21,-50,39,-40,43,-13,21,-26,-17,-29,-45,-12],navy,2.25)
        for j:CGFloat in [-27,-10,8,24] {
            mark(0x6285cb,2.4,[j,-44, j-5,-40,j-4,-36,j-5,-31])
        }
        patch(0xb5caf7,[-47,-11,-54,-30,-26,-37,0,-36,26,-36,47,-29,46,-10,26,-26,-25,-29,-47,-11],navy,2)
        for j:CGFloat in [-41,-34,-26,-18,-10,-2,6,14,22,30,38] {
            let yy = j*j*0.008
            mark(0x6c88c6,1.7,[j,-34+yy,j-0.06*j,-25+yy])
        }
        for side:CGFloat in [-1,1] {
            layer(side*44,4,-0.05*side) {
                oval(0xde7f3e,0,0,17,31,0x7f4532,2)
                oval(0xffbb66,side*2,-1,15,28,0xb6613b,1.7)
                for j:CGFloat in [-6,-1,5] { mark(0xca7844,1.4,[-side*3,j,-side*4,j+2]) }
                mark(0xffda91,2.1,[side*3,-11,side*8,-8,side*7,1,side*7,4])
                mark(0xdf803e,1.8,[0,6,side*2,9])
            }
        }
    }
}

enum KittenArt {
    static let space = CGColorSpace(name:CGColorSpace.sRGB)!
    static func canvas(_ w:Int,_ h:Int) -> CGContext {
        CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:space,
                  bitmapInfo:CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
    }
    static func image(_ kitten:Kitten, resolution:CGFloat=2.0) -> CGImage {
        let w = Int(160*resolution), h = Int(144*resolution)
        let c = canvas(w,h)
        c.scaleBy(x:resolution,y:resolution)
        c.translateBy(x:80,y:9);c.scaleBy(x:1,y:-1)
        Ink(c:c).draw(kitten)
        return Paper.finish(c,scale:resolution)
    }
    static let ball:CGImage = {
        let c=canvas(48,48)
        c.scaleBy(x:2,y:2)
        let ink=Ink(c:c)
        ink.oval(0xe1efff,12,12,18,17,0x9cb8d3,1.05)
        ink.oval(0xfafcff,11,13,16,14)
        ink.oval(0xffffff,8.5,16,8,6)
        ink.oval(0xc9e0f2,16,9,2.7,2)
        return c.makeImage()!
    }()
    static func draw(_ troupe:KittenTroupe, in c:CGContext) {
        if !troupe.friendFrame.isEmpty { c.draw(friends[troupe.friendPhase],in:troupe.friendFrame) }
        if let ladder=troupe.ladder {
            c.saveGState(); c.setAlpha(CGFloat(ladder.opacity))
            c.draw(ladder.image(),in:ladder.bounds); c.restoreGState()
        }
        for k in troupe.cats.sorted(by:{$0.routeZ < $1.routeZ}) {
            c.saveGState(); c.setAlpha(CGFloat(k.opacity))
            c.setFillColor(CGColor(srgbRed:0.10,green:0.14,blue:0.24,alpha:CGFloat(0.21*k.shadowAlpha/(1+k.hop/10))))
            let s = CGFloat(k.scale)
            c.fillEllipse(in:CGRect(x:CGFloat(k.point.x)-31*s,y:CGFloat(k.shadow)-1.3,width:62*s,height:3))
            c.draw(image(k),in:k.frame);c.restoreGState()
        }
        if let b=troupe.toss {
            c.draw(ball,in:CGRect(x:CGFloat(b.position.x)-6.5,y:CGFloat(b.position.y)-6.5,width:13,height:13))
        }
    }
}

// Independent small layers keep scrolling and clicks native. The flake pass
// is in front of the cats, and the crisp, high-DPI ink is below it.
final class KittenView:NSView {
    private var cast = [CALayer](), shadows = [CALayer]()
    private let ball = CALayer(), friendLayer = CALayer()
    private var last = -1
    private let rails=CALayer()
    private var lastInk=[Float](repeating:-10,count:8)
    init() {
        super.init(frame:.zero)
        wantsLayer = true
        layer?.addSublayer(friendLayer)
        layer?.addSublayer(rails)
        for _ in 0..<8 {
            let s = CALayer(); s.backgroundColor = CGColor(srgbRed:0.12,green:0.2,blue:0.32,alpha:0.23)
            s.cornerRadius = 1.5
            layer?.addSublayer(s); shadows.append(s)
            let a = CALayer(); layer?.addSublayer(a); cast.append(a)
        }
        ball.zPosition=5
        ball.contents = KittenArt.ball
        ball.isHidden = true
        layer?.addSublayer(ball)
    }
    required init?(coder:NSCoder) { nil }
    override func hitTest(_ point:NSPoint) -> NSView? { nil }
    func display(_ troupe:KittenTroupe) {
        guard last != troupe.frame else { return }
        last = troupe.frame
        CATransaction.begin();CATransaction.setDisableActions(true)
        friendLayer.isHidden = troupe.friendFrame.isEmpty
        if !friendLayer.isHidden {
            friendLayer.frame = troupe.friendFrame
            friendLayer.contents = KittenArt.friends[troupe.friendPhase]
        }
        rails.isHidden = troupe.ladder == nil
        if let r=troupe.ladder {
            rails.frame=r.bounds; rails.opacity=r.opacity; rails.contents=r.image()
        }
        for i in cast.indices {
            let hidden = i >= troupe.cats.count
            let sprite=cast[i], shade=shadows[i]
            sprite.isHidden = hidden;shade.isHidden = hidden
            if hidden { lastInk[i] = -10;continue }
            let k=troupe.cats[i], scale=CGFloat(k.scale)
            // Preserve full motion for the layer position. Ink at rest updates
            // on twos, while blinks, climbing and snow play use every pose.
            let moving = k.routeZ > 0 || k.blink>0 || k.hop>0 || k.alert>0 || k.nuzzle>0.05 || k.hit>0
            if moving || k.life < lastInk[i] || k.life-lastInk[i] >= 0.055 {
                sprite.contents=KittenArt.image(k,resolution:scale > 0.6 ? 1.75 : 1.25)
                lastInk[i]=k.life
            }
            sprite.zPosition=CGFloat(k.routeZ)
            sprite.frame = k.frame
            sprite.opacity = k.opacity
            shade.frame = CGRect(x:CGFloat(k.point.x)-30*scale,y:CGFloat(k.shadow)-1.5,width:60*scale,height:3)
            shade.opacity = k.opacity*k.shadowAlpha/(1+k.hop*0.1)
        }
        if let b=troupe.toss {
            ball.frame = CGRect(x:CGFloat(b.position.x)-6.5,y:CGFloat(b.position.y)-6.5,width:13,height:13)
        }
        ball.isHidden = troupe.toss == nil
        CATransaction.commit()
    }
}
