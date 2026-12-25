// Premultiplied BGRA, shared by the Win32 overlay and the offscreen tests.
// Snow surface lighting adapted from Snowhush's snow shader. See NOTICES.txt.
#pragma once
#include "scene.hpp"
namespace meezer {
using Pixel=uint32_t;
struct Image { int w=0,h=0; vector<Pixel> data; };
struct Assets {
    Image cast,grain;
    // Average the 2x RGB snow tile once, as mac/Sources/SnowGrain.swift does.
    void loadGrain(const Image& src) {
        grain={512,128,vector<Pixel>(512*128)};
        for(int i=0;i<512*128;++i) {
            auto p=src.data.data()+i/512*2048+i%512*2;
            Pixel q=0;
            for(int s:{0,8,16}){
                int total=2;
                for(int k:{0,1,1024,1025})total+=p[k]>>s&255;
                q|=Pixel(total/4)<<s;
            }
            grain.data[i]=q;
        }
    }
};
inline Pixel attenuate(Pixel c,int a) {
    return ((((c&0x00ff00ffu)*a)>>8)&0x00ff00ffu) |
           (((((c>>8)&0x00ff00ffu)*a))&0xff00ff00u);
}
inline Pixel over(Pixel bg,Pixel fg) {
    if(!(fg>>24))return bg;
    if((fg>>24)==255)return fg;
    return fg+attenuate(bg,256-(fg>>24));
}
struct Canvas {
    Pixel* p;
    int width,height;
    float scale;
    const Assets& art;
    void blend(int x,int y,Pixel c,float a) const {
        if(unsigned(x)>=unsigned(width) || unsigned(y)>=unsigned(height) || a<=0)return;
        Pixel &old=p[y*width+x];
        old=over(old,attenuate(c|0xff000000u,int(sat(a)*256)));
    }
    void dot(float x,float y,float r,Pixel color,float opacity,float soft=.24f,float vx=0,float vy=0)const{
        x*=scale;y*=scale;r*=scale;
        float dx=vx*.009f*scale,dy=vy*.009f*scale;
        float extent=r+std::abs(dx)+std::abs(dy)+1;
        float feather=max(.8f,r*soft);
        float norm=1/max(.0001f,dx*dx+dy*dy);
        for(int j=max(0,int(y-extent));j<=min(height-1,int(y+extent));j++)
            for(int i=max(0,int(x-extent));i<=min(width-1,int(x+extent));i++){
                float a=i+.5f-x,b=j+.5f-y;
                float t=clamp((a*dx+b*dy)*norm,-1.f,1.f);
                float dist=std::sqrt(sq(a-dx*t)+sq(b-dy*t));
                float alpha=ease((r+.4f-dist)/feather);
                blend(i,j,color,opacity*alpha);
            }
    }
    void rect(float x,float y,float w,float h,Pixel col,float opacity=1) const {
        int endX=min(width,int((x+w)*scale)),endY=min(height,int((y+h)*scale));
        for(int j=max(0,int(y*scale));j<endY;++j)
            for(int i=max(0,int(x*scale));i<endX;++i)blend(i,j,col,opacity);
    }
    void sprite(int cell,float x,float y,float w,float h,bool flip=false,int sw=160,int sh=144,
                float reveal=1,bool down=false) const {
        const auto& src=art.cast; int X=cell%16*160,Y=cell/16*144;
        float left=x*scale,top=y*scale,dx=sw/(w*scale),dy=sh/(h*scale);
        int right=min(width,int(std::ceil(left+w*scale)));
        int bottom=min(height,int(std::ceil(top+h*scale)));
        for(int j=max(0,int(top));j<bottom;j++){
            float v=(j+.5f-top)*dy-.5f;
            if(reveal<1 && (down?v>sh*reveal:v<sh*(1-reveal)))continue;
            int y0=clamp(int(v),0,sh-2),fy=int(sat(v-y0)*256);
            const Pixel* row=&src.data[(Y+y0)*src.w+X];
            for(int i=max(0,int(left));i<right;i++) {
                float u=(i+.5f-left)*dx-.5f;
                if(flip)u=sw-1-u;
                int x0=clamp(int(u),0,sw-2),fx=int(sat(u-x0)*256);
                auto r=row+x0;
                auto sample=[&](const Pixel* a){return attenuate(a[0],256-fx)+attenuate(a[1],fx);};
                Pixel fg=attenuate(sample(r),256-fy)+attenuate(sample(r+src.w),fy);
                if(fg)p[j*width+i]=over(p[j*width+i],fg);
            }
        }
    }
    void snow(const Band& b,float time)const{
        int end=min(width,int((b.x+b.width)*scale));
        for(int i=max(0,int(b.x*scale));i<end;i++){
            float x=(i+.5f)/scale;
            int index=b.at(x);
            if(!b.exposed[index])continue;
            float fx=(x-b.x)*.5f;
            int next=min(int(b.h.size())-1,index+1);
            float level=mix(b.h[index],b.h[next],sat(fx-index));
            if(level<=.02f)continue;
            float slope=(b.h[next]-b.h[max(index-1,0)])*.25f;
            float light=(1+.5f*slope)/std::sqrt(1.25f*(1+slope*slope));
            float rough=ease((level-1)/5);
            int start=max(0,int((b.base-level-3)*scale)),endY=min(height,int(b.base*scale));
            float sway=30*std::sin(x*.0043f);
            for(int j=start;j<endY;++j){
                float y=b.base-(j+.5f)/scale,depth=level-y;
                int tx=int(x)&511,ty=int(128-y-sway)&127;
                Pixel sample=art.grain.data[ty*512+tx];
                float direct=mix(.47f,(sample>>16&255)*1.25f/255,rough);
                float ambient=mix(.82f,(sample>>8&255)/255.f,rough);
                float rise=clamp(((sample&255)*6.f/255-3)*1.3f,-1.8f,2.2f);
                float d=depth+rise*rough*(1-ease((depth-1.5f)/3.5f));
                float alpha=sat(d*scale*.82f+.5f)*sat(level/.75f);
                if(alpha<=0)continue;
                float shade=(1-std::exp(-max(0.f,depth)/30))*.32f+(1-light)*.6f*std::exp(-max(0.f,depth)/5);
                float sky=(.3f+.7f*ambient)*(1-.3f*shade);
                float sun=direct*(1-.9f*shade)+.12f*std::exp(-max(0.f,d)/1.5f);
                float sparkle=(tx*71+ty*17)%173==0?.18f*sat(std::sin(time*1.6f+tx)):0;
                auto lane=[&](float a,float s){return Pixel(255*sat(std::sqrt(a*sky+s*sun)+sparkle));};
                blend(i,j,(lane(.373f,.8f)<<16)|(lane(.487f,.735f)<<8)|lane(.712f,.64f),alpha);
            }
        }
    }
    void draw(const Scene& s)const {
        for(auto& b:s.windows)snow(b,s.age);
        if(s.opt.floor)snow(s.ground,s.age);
        for(auto f:s.flakes){
            float alpha=f.alpha*s.opt.opacity*.01f*(.68f+.32f*f.depth);
            dot(f.x,f.y,f.r,0xfffdfe,alpha,f.depth>.95f?1.1f:.72f,f.dx,f.dy);
        }
        if(s.platforms)for(auto& b:s.ledges){
            rect(b.x+2,b.base-1,b.width-4,5,0x633b35);
            rect(b.x+3,b.base,b.width-6,2.5f,0xba7350);
            for(float x=b.x+6;x<b.x+b.width-4;x+=5){
                dot(x,b.base+4+std::sin(x*.13f),2.4f,0x264f46,.94f);
                dot(x+2,b.base+4,1.55f,0x559177,.92f);
            }
            int k=0;
            for(float x=b.x+10;x<b.x+b.width-5;x+=20,++k){
                bool gold=(k%2)==0;
                dot(x,b.base+5,6,gold?0xffbe45:0xe65a42,.25f+.12f*std::sin(s.age*3+k),1);
                dot(x,b.base+5,2.05f,gold?0xffc75a:0xdf4949,1);
                dot(x-.35f,b.base+4.4f,.79f,0xfff7c8,1);
            }
            snow(b,s.age);
        }
        auto t=s.trip;
        if(t.who>=0 && t.stage>0) {
            float d=t.lowY-t.highY;
            sprite(265+int(s.age*5)%4,min(t.foot,t.head)-19,t.highY-d*24/76,66,d*116/76,
                   t.side==0,66,116,t.stage,t.down);
        }
        if(s.opt.friendOn){
            float x=s.w*.5f,y=s.opt.floor?s.ground.top(x):s.h;
            sprite(256+int((1+std::sin(s.age*2))*3.49f+.5f),x-27,y-56,54,60,false,120,134);
        }
        auto cat=[&](const Cat& c){
            float scale=s.scale;
            sprite(c.outfit*32+c.pose,c.x-80*scale,c.y-135*scale,160*scale,144*scale,c.flip);
        };
        for(int i=0;i<int(s.cats.size());i++)if(i!=t.who)cat(s.cats[i]);
        if(t.who>=0)cat(s.cats[t.who]);
        if(s.toss.from>=0 && s.toss.time>.24f)
            sprite(264,s.toss.ball.x-7,s.toss.ball.y-7,14,14,false,48,48);
        for(auto q:s.puffs)dot(q.x,q.y,q.r,0xf8fcff,sat(q.life/q.span*1.6f),.68f,q.dx,q.dy);
    }
};
} // namespace meezer
