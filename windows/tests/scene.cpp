#include "../src/paint.hpp"
#include <cassert>
#include <cstdio>
using namespace meezer;
int main(){
    const Point away{-900,-900};
    for(int period:{10,20,45}){
        Wind wind{9326,0,period};
        for(int i=0;i<1000;i++){
            Point a=wind.target(i),b=wind.target(i+1);
            assert(std::abs(std::remainder(b.x-a.x,360.f))>=39.99f);
            double now=i*period+period-2.15;
            Point before=wind.sample(now,1);
            Wind changed=wind;changed.retime(now,period==10?45:10);
            Point after=changed.sample(now,1);
            assert(std::abs(before.x-after.x)<.0001f && std::abs(before.y-after.y)<.0001f);
        }
    }
    Scene s(1280,720,24,{});
    s.track({{1,{320,50,640,440},true},{2,{100,160,970,520},true}});
    s.freshCoat();
    assert(s.windows.size()==2 && !s.windows[1].exposed[s.windows[1].at(470)]);
    assert(s.windows[1].exposed[s.windows[1].at(270)]);
    s.track({{2,{245,200,1000,700},true}});
    assert(!s.puffs.empty() && s.windows.size()==1);
    s.clearSnow();
    for(float n:s.ground.h)assert(n==0);
    s.freshCoat();
    for(int i=0;i<18;i++)s.step(.033f,{},Point{345,196});
    assert(s.windows[0].h[s.windows[0].at(345)]<2);
    auto o=s.opt;o.windows=false;o.floor=false;o.friendOn=false;o.cats=0;
    s.configure(o);assert(s.windows.empty() && s.cats.empty() && !s.platforms);
    Assets art;
    art.cast={2560,2448,vector<Pixel>(2560*2448,0x80402010)};
    art.grain={512,128,vector<Pixel>(512*128,0xff7fce80)};
    int up=0,down=0,hits=0,frames=0;
    for(int w:{360,700,1024,1366,1920,2560})for(int n:{1,3,6,8}){
        Options opt; opt.size=n%3;opt.cats=n;
        int h=max(240,w*9/16);
        Scene desk(w,h,w+n,opt);
        desk.track({{11,{-240,40,610,232},true},{12,{300,145,700,190},true}});
        Wind wind{75481};
        float dpi=w<1024?1.25f:1.f;
        int W=int(w*dpi),H=int(h*dpi);
        vector<Pixel> px(W*H);
        Canvas surface{px.data(),W,H,dpi,art};
        bool stable=desk.platforms;
        int localUp=0,localDown=0,localHits=0;
        for(int i=0;i<3300;++i){
            auto before=desk.trip;auto ball=desk.toss;
            desk.step(.033f,wind.sample(i*.033,1),away);
            if(i%117==0)surface.draw(desk);
            if(before.who>=0 && desk.trip.who<0){
                if(before.down)++localDown;else ++localUp;
            }
            if(ball.from>=0 && desk.toss.from<0)++localHits;
            for(auto c:desk.cats){
                assert(c.x>=0 && c.x<w && c.y>0 && c.y<=h+3);
                assert(c.pose>=0 && c.pose<32 && c.outfit>=0 && c.outfit<8);
            }
            for(float v:desk.ground.h)assert(v>=0 && v<=24.01);
            ++frames;
        }
        assert(!stable || (localUp && localDown));
        assert(n<2 || desk.cats.size()<2 || localHits>0);
        up+=localUp;down+=localDown;hits+=localHits;
    }
    printf("PASS %d frames, %d ascents, %d descents, %d snowball hits, masks, wind, cursor and reset\n",frames,up,down,hits);
}
