// 角色原画署名 @Jemua就是芥末啦（小红书号 4970096268）。角色造型据原画改绘。
// See Resources/NOTICES.txt for illustration and code credits.
import AppKit
import simd

extension Ladder {
    // Painted in local points with a fixed hand-drawn wiggle. The rails extend
    // from the ground when ascending and drop from the ledge on the way down.
    func image() -> CGImage {
        let r=bounds
        let c=KittenArt.canvas(Int(r.width)*2,Int(r.height)*2)
        c.scaleBy(x:2,y:2)
        c.setLineCap(.round);c.setLineJoin(.round)
        let ink=Ink(c:c)
        let delta=high-low
        let length=CGFloat(simd_length(delta))
        c.translateBy(x:CGFloat(low.x)-r.minX,y:CGFloat(low.y)-r.minY)
        c.rotate(by:-atan2(CGFloat(delta.x),CGFloat(delta.y)))
        let wood=0xb87341, bark=0x6c3d2d, rim=0xf4bd79, green=0x236052
        let w:CGFloat = 9
        func tie(_ x:CGFloat,_ y:CGFloat,_ s:CGFloat) {
            ink.layer(x,y,0.2,s,s) {
                for side:CGFloat in [-1,1] {
                    ink.layer(0,0,0,side,1) {
                        ink.patch(0xd53f36,[0,0,5,-1,7,-4,6,-7,4,-6,2,-6,1,-8,2,-6,1,-3,0,0],0x89272a,0.85)
                        ink.patch(0xe84937,[0,0,6,7,8,6,8,3,9,-4,5,-4,0,0],0x85262a,1.15)
                        ink.mark(0xff8d65,1.05,[2,1,5,3])
                    }
                }
                ink.oval(0xffcf62,0,0,4,4,0x993a24,0.9)
            }
        }
        c.saveGState()
        let f=CGFloat(stage)
        c.clip(to:CGRect(x:-27,y: descending ? (1-f)*(length+22)-8 : -8,width:54,height:f*(length+28)))
        for j in 0...rungs {
            let y=length*CGFloat(j)/CGFloat(rungs)
            let path:[CGFloat]=[-w,y,-4,y+0.5,3,y-0.32,w,y+0.12]
            ink.mark(bark,3.7,path);ink.mark(rim,2.0,path)
            ink.mark(0xe3f5fa,1.0,[-6,y+1.15,-3,y+1.5,2,y+1.2,4,y+1.25])
        }
        for sign:CGFloat in [-1,1] {
            let x=sign*w
            let rail:[CGFloat]=[x,-3,x+0.4,length*0.35,x-0.8,length*0.8,x,length+6]
            ink.mark(bark,4.65,rail);ink.mark(wood,3.0,rail)
            ink.mark(rim,0.85,[x-0.65,-1,x-0.34,length+5])
            ink.oval(0xf3f9fc,x,length+6,5.3,3.3,0xb2d4e5,0.65)
            for j in 0..<rungs {
                let y=(CGFloat(j)+0.32)*length/CGFloat(rungs)
                let xx=x+2.15*sign
                ink.mark(green,2.1,[x-1.3*sign,y-4,x+3*sign,y-1,xx,y+2,xx,y+4.5])
                ink.mark(0x408171,1.25,[xx,y+0.6,xx+2*sign,y+4])
                let a = sin(CGFloat(t)*4+sign+CGFloat(j)*2)
                let hue: Int = j%3==0 ? 0xe35746:0xffce59
                c.saveGState(); c.setShadow(offset:.zero,blur:4,color:ink.color(hue,0.63+0.34*a))
                ink.oval(hue,xx,y,3.75,3.75,0x784c31,0.65); c.restoreGState()
                ink.oval(0xfff4c3,xx-0.2,y+0.31,1.9+a*0.65,1.9+a*0.65)
            }
        }
        tie(delta.x>0 ? -w:w,length+2,0.89)
        tie(delta.x>0 ? w:-w,length*0.28,0.65)
        c.restoreGState()
        return c.makeImage()!
    }
}

extension Ink {
    // Climbing has a dedicated pose. The paws take turns reaching the next
    // rung while the hind legs push and the tail counterbalances the head.
    func climbPose(_ k:Kitten) {
        let t=CGFloat(k.life), grip=CGFloat(k.grip), climb=CGFloat(k.climb)
        let winter=[0x95bafa,scarlet,sand,0x805494,0xfff7ef,0x24212b,0x483552,0x352c3b]
        let suit=winter[k.outfit], paw=k.outfit==0 ? gold : chocolate
        layer(0,0,0,CGFloat(k.direction),1) {
            let tail:[CGFloat]=[-12,-11,-29,-4,-45,-8+4*grip,-46,-20+5*sin(t*5)]
            mark(line,10,tail);mark(chocolate,6,tail)
            if k.outfit==3 {
                mark(0x703e29,6,[-53,0,20,-47]);mark(0xbb8050,3,[-53,0,20,-47])
                patch(0xeab160,[-42,-11,-46,-13,-58,-10,-63,-6,-58,-5,-60,-1,-65,0,-59,2,-56,8,-55,7,-52,2,-43,0,-42,-11],0x824729,1.6)
                mark(green,4,[-45,-12,-40,-4])
            }
            for s:CGFloat in [-1,1] {
                let y = -4-6*(1+s*grip)*climb
                let x = 2+12*s
                mark(line,14,[s*13,-20,x,y]);mark(suit,10,[s*13,-20,x,y])
                oval(paw,x+3,y,15,10,line,2)
            }
            oval(suit,-2,-23,48,32,line)
            oval(cream,4,-22,26,23)
            let at = -55-abs(grip)*2
            if k.outfit==5 || k.outfit==4 {
                // Use the skull and ghost's own faces, keeping their silhouettes.
                var pose=k; pose.direction=1; pose.gait=0
                layer(-4,1,0.045*grip,1,1) {costume(pose)}
            } else {
                layer(-2+grip*2,at,CGFloat(k.tilt)+0.052*grip,0.97,0.97) {head(k)}
            }
            for s:CGFloat in [-1,1] {
                let x=12+s*14
                let y = -21-7*(1-s*grip)*climb
                mark(line,12,[-6+s*18,-24,x-5,y])
                mark(suit,8,[-6+s*18,-24,x-5,y])
                oval(paw,x,y,14,12,line,2.1)
                mark(0xdcb28a,1.2,[x+1,y+2,x+3,y+3])
            }
        }
    }
}
