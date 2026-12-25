// Offscreen preview with the production renderer, a synthetic dusk landscape and taskbar.
// No desktop capture or system wallpaper is used.
#include "../src/paint.hpp"
#include <cstdio>
using namespace meezer;
constexpr int W=1100,H=420,B=44,D=2;
Image load(const char* path,int w,int h) {
    Image im{w,h,vector<Pixel>(w*h)};
    FILE* f=fopen(path,"rb");if(!f)std::exit(1);
    if(fread(im.data.data(),4,w*h,f)!=size_t(w*h))std::exit(2);
    fclose(f);
    for(auto& p:im.data)p=attenuate(p|0xff000000u,int((p>>24)*256/255));
    return im;
}
Pixel fade(Pixel a,Pixel b,float k){
    int alpha=int(256*sat(k));
    return 0xff000000u|attenuate(a,256-alpha)+attenuate(b,alpha);
}
void twilight(Canvas& c){
    std::mt19937 g(786);
    auto random=[&](){return (g()%10000)/10000.f;};
    auto ridge=[](float x,int n){
        return 182.f+44*n+24*std::sin(x*.008f+1.6f*n)+19*std::sin(x*.019f+n)+
            4*std::sin(x*.086f)+2*std::cos(x*.14f)+1.5f*std::sin(x*.77f);
    };
    for(int i=0;i<W*D;++i){
        float x=float(i)/D;
        for(int j=0;j<(H+B)*D;++j){
            float y=float(j)/D;
            Pixel color=y<116?fade(0x17284c,0x746f9b,y/116):fade(0x746f9b,0xffb698,(y-116)/100);
            float d=std::sqrt(sq(x-798)+sq(y-78));
            color=fade(color,0xffeabc,.27f*std::exp(-d/55));
            if(d<21 && sq(x-805)+sq(y-72)>sq(18.f))color=0xffffe9c1;
            for(int n=0;n<3;n++){
                float z=y-ridge(x,n);
                if(z<0)continue;
                Pixel rock=n==0?0x65648b:n==1?0x454f76:0x333f61;
                float line=std::sin(x*.093f+y*.055f)+std::sin((x-y)*.195f);
                color=fade(rock,0xffb0b2,.16f*z/90);
                if(n<2 && z<8+6*line)color=fade(rock,0xffd9c5,.52f-.24f*n);
            }
            if(y>278)color=fade(0x8d88a4,0x202e4b,(y-278)/110+.07f*std::sin(y*1.9f+x*.019f));
            if(y>358+13*std::sin(x*.012f)+6*std::sin(x*.037f))color=fade(0x7685ab,0x40567a,(y-362)/47);
            c.p[j*c.width+i]=color;
        }
    }
    for(int k=0;k<220;k++)c.dot(random()*W,random()*128,.42f+.4f*random(),0xffefcf,random()*.6f);
    auto pine=[&](float x,float bottom,float h,Pixel col){
        c.rect(x-h*.015f,bottom-h,h*.03f,h,col);
        for(int k=0;k<8;k++){
            float o=k*.105f;
            for(int i=0;i<int(h*.23f*D);i++){
                float a=i/float(D),width=a*(.33f+.085f*k)*(.7f+.3f*random());
                c.rect(x-width,bottom-h+h*o+a,2*width,1,col);
            }
        }
    };
    for(int i=0;i<480;i++){
        float x=random()*W;
        pine(x,279,random()*43+6,0x303d5c);
    }
    auto lodge=[&](float x,float y,float a) {
        c.rect(x-23*a,y-22*a,46*a,22*a,0x29344d);
        for(int j=0;j<3;++j){
            c.rect(x+(j*14-17)*a,y-15*a,5*a,7*a,0xffc574);
            c.dot(x+(j*14-15)*a,y-12*a,14*a,0xff9850,.18f,1);
        }
        for(int i=0;i<int(28*a*D);i++){
            float d=i/float(D),z=std::abs(d-14*a);
            c.rect(x-26*a+d*1.95f,y-36*a+z*.9f,1.8f,5*a,0x2c304a);
            c.rect(x-26*a+d*1.95f,y-37*a+z*.9f,1.8f,2*a,0xc2b6c4);
        }
    };
    for(int i=0;i<85;i++){
        float x=random()*W;
        c.dot(x,259+random()*16,1+random(),0xffce7d,.83f);
        c.rect(x,282+random()*17,3+random()*6,.6f,0xffc679,.42f);
    }
    for(int i=0;i<4;i++)lodge(290+i*110,279,.56f+.45f*random());
    for(int k=0;k<270;k++){
        float x=random()*W;
        pine(x,368+13*std::sin(x*.012f)+6*std::sin(x*.037f),random()*35+8,0x243857);
    }
    for(int k=0;k<27;k++){
        float x=random()*190;
        pine(x,419,50+(1-x/200)*random()*185,0x192b43);
        pine(W-x,419,50+(1-x/200)*random()*185,0x182b43);
    }
    c.rect(0,H,W,B,0x152033); c.rect(0,H,W,1,0x456084);
    float x=W/2-150,y=H+22;
    for(int k=0;k<4;k++)c.rect(x-10+11*(k%2),y-10+11*(k/2),9,9,0x4bacec);
    c.rect(x+33,y-12,111,24,0x39475e);for(float a:{33.f,144.f})c.dot(x+a,y,12,0x39475e,1);
    c.dot(x+37,y-1,5,0xe0edff,1);c.dot(x+37,y-1,3.5,0x39475e,1);
    for(int j=0;j<4;j++)c.dot(x+40+j,y+2+j,1,0xe0edff,1);
    for(int i=0;i<3;i++)c.rect(x+56+18*i,y-2,14,3,0x73849b);
    x+=185;c.rect(x-11,y-8,11,6,0xffbd48);c.rect(x-11,y-5,22,14,0xffd470);
    x+=40;c.dot(x,y,11,0x40c4c6,1);c.dot(x+2,y-1,7,0x2174d2,1);c.dot(x+3,y-2,5,0x152033,1);
    x+=40;c.rect(x-9,y-10,18,20,0xa8dcfe);
    for(int i=0;i<4;i++)c.rect(x-6,y-6+i*4,12,1.5,0x5871a8);
    x+=40;c.dot(x,y,11,0x966bd3,1);c.dot(x,y,7,0xffcf7a,1);
    for(int i=0;i<6;i++){
        float angle=i*1.0472f;
        c.dot(W-87+6*std::cos(angle),y+6*std::sin(angle),2.2f,0xa6e1ff,1);
    }
    c.dot(W-87,y,3,0xfafcfe,1);
    for(int i=0;i<4;i++)c.rect(W-58+i*3.5f,y+5-i*3,2.3f,3*i+2,0xe1eaf4);
    c.rect(W-34,y-4,16,9,0xedf8ff);c.rect(W-32,y-2,12,5,0x86deb1);
}
int main(int argc,char** argv){
    Assets art;
    art.cast=load("build/cast.bgra",2560,2448);
    art.loadGrain(load("build/grain.bgra",1024,256));
    vector<Pixel> wallpaper(W*(H+B)*D*D), frame(wallpaper.size());
    Canvas bg{wallpaper.data(),W*D,(H+B)*D,D,art};
    twilight(bg);
    Canvas overlay{frame.data(),W*D,H*D,D,art};
    Options opt;opt.size=2;opt.intensity=3;opt.opacity=100;
    Scene s(W,H,190,opt);s.freshCoat(); Wind wind{586};
    int count=argc>1?std::atoi(argv[1]):150;
    for(int t=0;t<count;t++){
        for(int j=0;j<2;j++)s.step(1.f/30,wind.sample(s.age,1),{-200,-200});
        if(argc>2 && t!=count-1)continue;
        std::copy(wallpaper.begin(),wallpaper.end(),frame.begin());
        overlay.draw(s);
        fwrite(frame.data(),4,frame.size(),stdout);
    }
}
