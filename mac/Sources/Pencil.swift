import CoreGraphics
import Foundation

// The tooth of the paper is fixed in character coordinates. A fine-grained
// displacement breaks the edge of the pigment, a slower one follows the stroke.
enum Paper {
    struct Grain {
        var offset: Int32
        var tint: Int16
        var showThrough: UInt8
    }
    static var stock = [Int:[Grain]]()
    static func sheet(_ w:Int,_ h:Int,scale s:Double) -> [Grain] {
        if let existing = stock[w] { return existing }
        var seed:UInt64 = 1753
        func rnd() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed>>40)/8388608 - 1
        }
        let field = (0..<256*256).map{ _ in rnd() }
        func tooth(_ x: Double, _ y: Double) -> Double {
            let ix = Int(x), iy = Int(y)
            let u = x-Double(ix), v = y-Double(iy)
            let i = 256*iy+ix
            let a = field[i] + (field[i+1]-field[i])*u
            let b = field[i+256] + (field[i+257]-field[i+256])*u
            return a + (b-a)*v
        }
        var pixels = [Grain]()
        pixels.reserveCapacity(w*h)
        for y in 0..<h {
            for x in 0..<w {
                let a = Double(x)/s, b = Double(y)/s
                let dx = tooth(a/5.7,b/5.7)*0.62 + tooth(a/1.7,b/1.7)*0.23 + rnd()*0.36
                let dy = tooth(a/4+81,b/4)*0.65 + tooth(a/1.4,b/1.4+30)*0.21 + rnd()*0.38
                let xx = min(max(0,x+Int((dx*s).rounded())),w-1)
                let yy = min(max(0,y+Int((dy*s).rounded())),h-1)
                let fine = 9*rnd()+6*rnd()
                let paper = tooth(a*0.83+12,b*1.12)*11 + tooth(a*0.18,b*0.31)*5
                let grain = rnd() > 0.965 ? Int((rnd()+1)*18) : 0
                pixels.append(Grain(offset:Int32(yy*w+xx),tint:Int16(fine+paper),showThrough:UInt8(grain)))
            }
        }
        if w <= 520 { stock[w] = pixels }
        return pixels
    }
    static func finish(_ c: CGContext,scale: CGFloat) -> CGImage {
        let w=c.width, h=c.height
        let final=KittenArt.canvas(w,h)
        let src=c.data!.assumingMemoryBound(to:UInt32.self)
        let dst=final.data!.assumingMemoryBound(to:UInt32.self)
        let paper=sheet(w,h,scale:Double(scale))
        for i in 0..<(w*h) {
            let p=paper[i]
            let v=src[Int(p.offset)]
            if v == 0 { continue }
            let a = Int(v >> 24)
            let delta = Int(p.tint) + Int(p.showThrough)
            let b = min(a,max(0,Int(v & 255)+delta+1))
            let g = min(a,max(0,Int((v >> 8) & 255)+delta))
            let r = min(a,max(0,Int((v >> 16) & 255)+delta+1))
            dst[i] = UInt32((a<<24) | (r<<16) | (g<<8) | b)
        }
        return final.makeImage()!
    }
}
