// 角色原画署名 @Jemua就是芥末啦（小红书号 4970096268）。角色造型据原画改绘。
// See Resources/NOTICES.txt for illustration and code credits.
#if DIAGNOSTICS
import AppKit
import MetalKit
enum TestRender {
    static func png(_ image: CGImage,_ path: String) {
        let rep=NSBitmapImageRep(cgImage:image)
        try! rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:path))
    }
    // Compare the open/closed mouth poses inside the eye ellipses at 4x.
    static func checkEyes() {
        func face(_ k: Kitten) -> [UInt32] {
            let c = KittenArt.canvas(400,400)
            c.translateBy(x:200,y:200)
            c.scaleBy(x:4,y:-4)
            c.setLineJoin(.round); c.setLineCap(.round)
            Ink(c:c).faceFeatures(k)
            return Array(UnsafeBufferPointer(start:c.data!.assumingMemoryBound(to:UInt32.self),count:400*400))
        }
        var poses=0, sampled=0
        for role in [0,1,2,3,6,7] {
            for gaze:Float in [-1,0,1] {
                for blink:Float in [0,0.32,0.7] {
                    var k=Kitten(outfit:role)
                    k.eyes=V2(-gaze,gaze); k.blink=blink
                    k.smile=0; let rest=face(k)
                    k.smile=1; let grin=face(k)
                    precondition(rest != grin)
                    let height=1-Double(blink)*0.96
                    for y in 90..<305 {
                        for x in 62..<338 {
                            let dx=abs((Double(x)+0.5-200)/4)-18.35
                            let dy=(Double(y)+0.5-200)/4-1+Double(gaze)*1.55
                            let u=(dx*cos(0.08)-dy*sin(0.08))/12.85
                            let v=(dx*sin(0.08)+dy*cos(0.08))/(18.25*height)
                            if u*u+v*v < 0.99 {
                                precondition(rest[y*400+x] == grin[y*400+x], "Mouth occluded eye")
                                sampled+=1
                            }
                        }
                    }
                    poses+=1
                }
            }
        }
        FileHandle.standardError.write(Data("Eye isolation OK: \(poses) pose pairs, \(sampled) pixels\n".utf8))
    }

    static func art() {
        let c=KittenArt.canvas(1320,660), ink=Ink(c:c)
        c.setFillColor(ink.color(0x48617c)); c.fill(CGRect(x:0,y:0,width:1320,height:660))
        for j in 0..<3 {
            var k = Kitten(outfit:j)
            k.eyes = V2(0.43,0.3); k.tilt = [0.08,-0.16,0.07][j]
            c.draw(KittenArt.image(k,resolution:3),in:CGRect(x:440*j-20,y:204,width:480,height:432))
            k.squint=1;k.nuzzle=1;k.cap=1
            c.draw(KittenArt.image(k,resolution:1.5),in:CGRect(x:440*j+5,y:16,width:200,height:180))
            k.nuzzle=0;k.squint=0;k.hop=20;k.smile=1;k.gait=1;k.stridePhase=1.4
            c.draw(KittenArt.image(k,resolution:1.5),in:CGRect(x:440*j+190,y:16,width:200,height:180))
        }
        png(c.makeImage()!,"art.png")
        let icon=KittenArt.canvas(1024,1024), p=Ink(c:icon)
        icon.saveGState()
        let shape = CGPath(roundedRect:CGRect(x:90,y:90,width:844,height:844),cornerWidth:191,cornerHeight:191,transform:nil)
        icon.setShadow(offset:CGSize(width:0,height:-10),blur:16,color:p.color(0x152746,0.26))
        p.paint(shape,0x5da7e0,nil,0)
        icon.restoreGState()
        icon.addPath(shape);icon.clip()
        let g=CGGradient(colorsSpace:KittenArt.space, colors:[p.color(0x84cce2),p.color(0x354e9c)] as CFArray, locations:nil)!
        icon.drawLinearGradient(g,start:CGPoint(x:430,y:80),end:CGPoint(x:582,y:940),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
        for (x,y,r) in [(210,710,16),(746,806,21),(836,683,13),(130,531,10),(868,397,16),(328,847,10),(799,283,9)] { p.oval(p.white,CGFloat(x),CGFloat(y),CGFloat(r*2),CGFloat(r*2)) }
        var k=Kitten(outfit:0); k.tilt = -0.1;k.eyes = V2(0.32,0.5);k.smile=0.94;k.cap=0.7
        icon.draw(KittenArt.image(k,resolution:7),in:CGRect(x:-48,y:43,width:1120,height:1008))
        p.patch(0xe5f7ff,[22,-1,0,20,11,111,55,172,258,264,401,106,578,152,705,200,895,204,961,130,1002,59,965,4,932,-20],nil)
        png(icon.makeImage()!,"Icon.png")
    }
}
#endif
