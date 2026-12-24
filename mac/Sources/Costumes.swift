// 角色原画署名 @Jemua就是芥末啦（小红书号 4970096268）。角色造型据原画改绘。
// See Resources/NOTICES.txt for illustration and code credits.
import AppKit

// The props and cape are separate from the eyes so the pupils can follow the cursor.
extension Ink {
    func star(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat,_ fill:Int) {
        let path=CGMutablePath()
        for i in 0..<10 {
            let a = CGFloat(i) * .pi/5
            let len = i%2 == 0 ? r : 0.47*r
            let p = CGPoint(x:x+sin(a)*len,y:y-cos(a)*len)
            if i==0 { path.move(to:p) } else { path.addLine(to:p) }
        }
        path.closeSubpath();paint(path,fill,nil,0)
    }
    func witchHat(_ k:Kitten) {
        layer(-6,-17,-0.21) {
            oval(0x42365d,2,-9,86,24); patch(0x604382,[-55,-2,-61,-18,-21,-27,-3,-27,32,-29,65,-20,60,-9,56,-5,49,-3,43,-4,31,-17,-9,-14,-27,-4,-35,0,-50,4,-55,-2],0x44275e,2)
            patch(0x8457ad,[-38,-13,-34,-28,-24,-35,-29,-40,-36,-39,-41,-35,-46,-36,-38,-41,-41,-56,-27,-48,-16,-52,1,-50,21,-22,10,-16,-14,-18,-38,-13],0x4b325f,2.2)
            patch(0xc4db6e,[-36,-17,-21,-26,-3,-29,18,-28,21,-24,24,-22,25,-19,3,-20,-16,-15,-37,-9],0x5d6344,1.8)
            star(-19,-36,6,0xffe5a3);star(-5,-33,5,0xffe5a3);star(-31,-44,3.5,gold)
            mark(0xb992db,1.6,[-51,-9,-47,-8]);mark(0xb992db,1.5,[-49,-12,-45,-11])
        }
    }
    func reaperHood() {
        let cloth=0x302936
        patch(cloth,[-39,-17,-39,-42,-26,-52,-19,-34, -7,-36,4,-35,16,-34, 26,-49,33,-47,40,-18, 57,-5,58,22,38,26, 52,9,34,-21,0,-21, -32,-21,-51,4,-39,24,-57,14,-52,-5,-39,-17],0x201a24,2.4)
        mark(0x514454,2,[24,-37,32,-36,34,-25,36,-19])
    }
    func costume(_ k:Kitten) {
        let t = CGFloat(k.life), walk=CGFloat(k.gait)*sin(CGFloat(k.stridePhase))
        let sway = 0.11*sin(t*2.35), role=k.outfit, bone=0xffeed9
        let bob = abs(walk)*3 + sin(t*2.7)*1.7
        let ink=0x231e29
        let pitch=CGFloat(k.tilt)-0.05*walk
        let eyes=CGFloat(k.squint)
        let rise = 6+4.7*sin(t*2.2)
        layer(0,-bob,0,CGFloat(k.direction)*0.94,0.94) {
            switch role {
            case 3:
                layer(0,-rise) {
                    layer(-1,-6,0.06*sin(t*1.9)-0.10) {
                        patch(0xdb9955,[-39,-4,-54,-8,-57,-14,-68,-12,-59,-9,-62,-5,-69,-3,-63,-1,-63,2,-71,8,-59,5,-58,7,-65,13,-49,10,-49,4,-38,3],0x794433,1.4)
                        for j:CGFloat in [-5,1,5] { mark(0xeec78a,1.5,[-61,j*1.6,-43,j*0.5]) }
                        mark(0x693e2e,6,[-42,0,48,0]);mark(0xbf8151,2.6,[-41,-1,47,-1])
                        mark(green,5,[-43,-5,-43,5])
                    }
                    mark(line,10,[-18,-13,-42,-13,-52,-37,-42,-31])
                    mark(chocolate,6.4,[-18,-13,-42,-13,-52,-37,-42,-31])
                    oval(cream,-3,-17,54,31,line)
                    for s:CGFloat in [-1,1] {
                        oval(chocolate,14*s,-5,13,11,line)
                        oval(cream,14*s,-12,13,14,line)
                    }
                    layer(4,-49,pitch,0.91,0.91) { head(k) }
                    star(-50,-49+5*sin(t*4),4,gold); star(48,-32,3.5,gold)
                }
            case 4:
                layer(0,-rise) {
                    let hem = 4.5*sin(t*4)
                    mark(line,10,[-25,-16,-45,-9,-52,-34,-60,-26])
                    mark(chocolate,6,[-25,-16,-45,-9,-52,-34,-60,-26])
                    patch(0xfff7ec,[-49,-9,-34,-16,-46,-26,-45,-46,-43,-69,-37,-85,-28,-94,-22,-99,-18,-84,-12,-84,0,-81,14,-81,22,-90,33,-99,34,-94,39,-76,51,-46,51,-33,32,-25,27,-13,36,-7,29,hem-2,20,hem+3,9,-12,1,0,-13,10,-16,-12,-28,-6,-39,-2,-46,-4,-49,-9],0x8e7973,2.0)
                    mark(0xb9a19a,2,[-37,-14,-28,-10,-30,-20,-20,-21])
                    for s:CGFloat in [-1,1] {
                        layer(15*s,-48,pitch,1,max(0.06,1-CGFloat(max(k.squint,k.blink)))) {
                            let eye=CGPath(ellipseIn:CGRect(x:-11,y:-16.5,width:22,height:33),transform:nil)
                            paint(eye,white,nil,0)
                            c.saveGState(); c.addPath(eye); c.clip()
                            oval(0x221a1e,-3*s+CGFloat(k.eyes.x)*2,-CGFloat(k.eyes.y)*3,15,27)
                            c.restoreGState()
                            paint(eye,nil,0x91776c,2)
                        }
                        layer(15*s,-21,s*sway) {
                            patch(0xfffaf2,[-10,2,-6,-8,5,-8,12,-3,17,1,12,7,5,4,1,2,-4,6,-10,2],0x967f78,1.7)
                        }
                        mark(0xe4bfb0,2,[32*s,-38,35*s,-40])
                    }
                }
            case 5:
                oval(ink,0,-22,51,35,line)
                for s:CGFloat in [-1,1] {
                    layer(16*s,-9+s*walk*5,s*walk*0.4) {
                        oval(ink,0,0,16,20,line);mark(bone,4,[0,-6,0,5]);mark(bone,4,[-2,4,2,4])
                    }
                    layer(23*s,-23,s*(0.54+0.3*sin(t*4))) {
                        oval(ink,0,0,15,23,line);mark(bone,4,[0,-6,0,6]);mark(bone,3,[-2,6,2,6])
                    }
                    for y:CGFloat in [-25,-18] { mark(bone,3.3,[4*s,y,14*s,y-1]) }
                }
                mark(bone,4,[0,-28,0,-16]);mark(bone,4,[-12,-11,-4,-8,6,-8,12,-11])
                layer(0,-55,pitch) {
                    for s:CGFloat in [-1,1] {
                        patch(ink,[15*s,-26,25*s,-36,38*s,-42,43*s,-39,45*s,-33,42*s,-17,37*s,-12],ink)
                        patch(bone,[28*s,-26,33*s,-30,36*s,-33,40*s,-32,41*s,-30,39*s,-27,38*s,-23],nil)
                    }
                    oval(ink,0,-1,96,66,line)
                    patch(bone,[-37,1,-38,-19,-22,-28,0,-28,22,-28,40,-20,39,5,39,18,28,27,15,23,12,29,5,29,0,25,-4,30,-12,28,-14,24,-30,27,-39,18,-37,1],line)
                    for s:CGFloat in [-1,1] {
                        oval(0x171522,s*18,0,24, max(4,37*(1-max(eyes,CGFloat(k.blink)))))
                        oval(ink,s*3,11,4,5)
                    }
                }
            default:
                let vamp = role == 6
                let robe = vamp ? 0x3f314a : 0x302933
                patch(robe,[-32,0,-24,-9,-29,-30,-23,-43, -14,-50,22,-42,27,-34,24,-23,30,-6,36,-1, 25,-5,15,4,7,-2,-7,3,-17,-4,-32,0],ink)
                if vamp {
                    oval(cream,0,-18,31,28,line)
                    for s:CGFloat in [-1,1] {
                        oval(chocolate,s*13,-2+walk*s*3,10,8,line)
                        patch(0x8c283c,[17*s,-24,36*s,-21,62*s,-45,53*s,-71,42*s,-64,32*s,-61,15*s,-66],ink,3.7)
                        oval(ink,s*5,-23,12,6,0x795478,1.3)
                        mark(ink,2.2,[0,-24,3*s,-12])
                    }
                }
                layer(0,-56,pitch,0.93,0.95) { head(k) }
                if vamp {
                    layer(-29,-22,-0.1+sway) {
                        mark(0x7d5238,6,[0,14,0,-15]);mark(gold,3.5,[0,14,0,-15])
                        mark(0x7d5238,6,[-8,-7,8,-7]);mark(gold,3.5,[-8,-7,8,-7])
                        oval(chocolate,0,6,14,11,line)
                    }
                    oval(chocolate,20,-15,10,10,line)
                } else {
                    layer(24,-21,sway*0.52) {
                        mark(0x5a371f,6,[-25,18,40,-60]);mark(0xba8852,3,[-25,18,40,-60])
                        patch(0xdad9e2,[29,-48,54,-38,49,-15,20,-3,36,-23,34,-27,22,-40],0x726573,2)
                        mark(0xfff7e2,2.1,[35,-40,43,-31,40,-20,31,-14])
                        oval(chocolate,-2,-8,12,11,line)
                    }
                    layer(-45,-34,sway) {
                        oval(chocolate,0,10,15,10,line)
                        patch(0xfff2d6,[-8,-9,-7,-3,4,4,8,9,-8,9,-2,0,7,-5,8,-9],0x886345,1.4)
                        for s:CGFloat in [-1,1] { mark(0xb77842,3.8,[-11,10*s,11,10*s]) }
                        mark(gold,2,[-4,7,4,7])
                    }
                }
            }
        }
    }
}
