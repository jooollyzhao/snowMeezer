// Reuse the macOS procedural drawings, including Paper.finish. No reference JPGs are needed.
// Run tools/bake.sh on macOS. Windows builds consume the generated resource directly.
import AppKit
import ImageIO

@main
enum Bake {
    static func png(_ image: CGImage) -> Data {
        let data = NSMutableData()
        let dest = CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, image, nil)
        precondition(CGImageDestinationFinalize(dest))
        return data as Data
    }
    static func main() throws {
        let ctx = KittenArt.canvas(2560, 2448)
        ctx.interpolationQuality = .high
        func stamp(_ id: Int, _ image: CGImage, w: Int = 160, h: Int = 144) {
            let x = id % 16 * 160, y = 2448 - id / 16 * 144 - h
            ctx.draw(image, in: CGRect(x:x,y:y,width:w,height:h))
        }
        for outfit in 0..<8 {
            for i in 0..<32 {
                autoreleasepool {
                    var k = Kitten(outfit:outfit)
                    let phase = Float(i % 8) * .pi / 4
                    k.life = phase / 3
                    k.tilt = sin(phase) * 0.045
                    k.stridePhase = phase
                    switch i {
                    case 8..<16: k.gait = 1
                    case 16..<24: k.climb = 1; k.grip = sin(phase); k.eyes.y = 0.85
                    case 24: k.blink = 1
                    case 25: k.nuzzle = 1; k.smile = 1; k.squint = 1
                    case 26: k.eyes = V2(0.9,0.9); k.tilt = 0.13
                    case 27: k.eyes = V2(0.9,-0.55); k.tilt = -0.09
                    case 28: k.rear = 1; k.throwing = 0.42
                    case 29: k.throwing = 0.19; k.smile = 1
                    case 30: k.squint = 1; k.tilt = -0.14; k.cap = 1
                    case 31: k.hop = 13; k.smile = 1
                    default: break
                    }
                    stamp(outfit*32+i,KittenArt.image(k,resolution:1.5))
                }
            }
        }
        for i in 0..<8 { stamp(256+i, KittenArt.friends[i*2], w:120,h:134) }
        stamp(264,KittenArt.ball,w:48,h:48)
        for i in 0..<4 {
            let ladder = Ladder(low:V2(0,0), high:V2(28,76), opacity:1, rungs:7,
                                descending:false, stage:1,t:Float(i)*0.39)
            stamp(265+i,ladder.image(),w:66,h:116)
        }
        try png(ctx.makeImage()!).write(to:URL(fileURLWithPath:"assets/cast.png"))
        // ICO directory entries point to the PNG representations of the macOS icon.
        let icon = NSImage(contentsOfFile:"../mac/Resources/AppIcon.icns")!
        let sizes = [16,24,32,48,64,128,256]
        let icons = sizes.map { size -> Data in
            let c=KittenArt.canvas(size,size)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(cgContext:c,flipped:false)
            NSGraphicsContext.current?.imageInterpolation = .high
            icon.draw(in:NSRect(x:0,y:0,width:size,height:size))
            NSGraphicsContext.restoreGraphicsState()
            return png(c.makeImage()!)
        }
        var file = Data([0,0,1,0,UInt8(icons.count),0])
        var pos = 6+16*icons.count
        for (n,blob) in zip(sizes,icons) {
            let b=UInt8(n%256)
            file.append(contentsOf:[b,b,0,0,1,0,32,0])
            for v in [blob.count,pos] {
                withUnsafeBytes(of:UInt32(v).littleEndian) { file.append(contentsOf:$0) }
            }
            pos += blob.count
        }
        icons.forEach { file.append($0) }
        try file.write(to:URL(fileURLWithPath:"assets/app.ico"))
    }
}
