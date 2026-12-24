// 角色原画署名 @Jemua就是芥末啦（小红书号 4970096268）。角色造型据原画改绘。
// See Resources/NOTICES.txt for illustration and code credits.
import AppKit

// The blue scarf and knit hat of the little snowman in the winter print.
extension KittenArt {
    static let friends:[CGImage] = (0...16).map { frame in
        let f=CGFloat(frame)/16
        let c=canvas(300,336), ink=Ink(c:c)
        c.scaleBy(x:3,y:3);c.translateBy(x:50,y:5);c.scaleBy(x:1,y:-1)
        c.setLineCap(.round);c.setLineJoin(.round)
        let edge=0x698da4, snow=0xfff8ef, ice=0x97dbed, twig=0xa15b36
        ink.oval(0xd4e5ef,0,-3,65,9)
        for side:CGFloat in [-1,1] {
            ink.layer(20*side,-33,side*(side == 1 ? -0.8*f:0.21),side,1) {
                ink.mark(twig,2.4,[0,0,11,-5,22,-15,23,-21])
                ink.mark(twig,2.1,[17,-13,26,-11]);ink.mark(twig,2.1,[20,-16,17,-22])
            }
        }
        ink.patch(snow,[-33,-18,-36,-43,-13,-56,2,-54,30,-52,39,-24,30,-9,23,4,-30,6,-33,-18],edge,1.8)
        ink.mark(0xe1e6ef,3.5,[-28,-15,-23,-5,-12,-4,-6,-4])
        for y:CGFloat in [-15,-27] { ink.oval(0x59667b,-3,y,5.5,5.5) }
        ink.layer(0,-63,-0.15+f*0.09) {
            ink.oval(snow,0,-1,54,51,edge,1.8)
            ink.oval(0x3e3334,-8,-3,6.8,8);ink.oval(0x3e3334,12,-5,6.4,7.5)
            ink.patch(0xef8445,[0,4,-1,0,6,-2,25,-7,28,-8,30,-6,25,-3,5,9,1,9,0,4],0xc45c39,1.3)
            ink.patch(0x56a3c0,[-23,-15,-27,-33,1,-44,14,-22,0,-26,-10,-22,-23,-15],edge,1.7)
            ink.mark(ice,5,[-24,-13,-14,-25,1,-26,14,-21])
            ink.oval(ink.white,-17,-31,11,10,0x8cbfcb,1.4)
        }
        ink.patch(ice,[-27,-43,-16,-48,12,-45,24,-46,30,-44,29,-37,23,-36,14,-35,1,-37,-15,-35,-32,-31,-34,-39,-27,-43],edge,1.8)
        ink.layer(17,-39,0.16-0.34*f) {
            ink.patch(ice,[-7,1,-6,7,-2,13,9,19,13,19,16,16,16,12,11,10,6,5,5,0],edge,1.65)
            for j:CGFloat in [9,12,15] { ink.mark(edge,1.4,[j,25-j*0.65,j+3,27-j*0.65]) }
        }
        ink.mark(0xdff7ff,2,[-24,-41,-14,-44,-7,-41,1,-42])
        return Paper.finish(c,scale:3)
    }
}
