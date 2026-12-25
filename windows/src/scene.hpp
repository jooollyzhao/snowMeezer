// snowMeezer, noncommercial. See ../NOTICES.txt and ../../LICENSE.
// Simulation in logical pixels, origin at the work area's top left.
#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <vector>
#include <utility>
#include <random>

namespace meezer {
using std::min;
using std::max;
using std::clamp;
using std::vector;
inline float sq(float a) { return a*a; }
inline float sat(float a) { return clamp(a,0.f,1.f); }
inline float mix(float a,float b,float t) {return a+(b-a)*t;}
inline float ease(float t) { t=sat(t); return t*t*(3-2*t); }
struct Point { float x=0,y=0; };
struct Rect {
    float left,top,right,bottom;
    bool contains(Point p) const {return left<=p.x && p.x<right && top<=p.y && p.y<bottom;}
};
struct Options {
    int intensity=2, opacity=80, cats=6, size=1, costumes=0;
    int wind=1, period=20; // 0 calm, 1 wandering, 2 left, 3 right
    bool floor=true, windows=true, friendOn=true, roam=true, play=true, hideFull=true;
};

// Match the Mac's two opposite headings per pair and four-second eased turn.
struct Wind {
    uint32_t seed;
    double start=0;
    int period=20;
    float random(uint32_t n) const {
        n+=seed; n^=n>>16; n*=0x7feb352d; n^=n>>15; n*=0x846ca68b;
        return ((n^(n>>16))>>8)/16777216.f;
    }
    bool right(int n) const {return (random(n/2)<.5f)==(n%2==0);}
    Point target(int n) const {
        float tilt=80*random(100003+n)-40;
        if(n>0 && right(n)==right(n-1))
            tilt=(random(100002+n)<.5f?1:-1)*(40+10*random(200003+n));
        return {(right(n)?1:-1)*(90+tilt),.24f+.40f*random(300003+n)};
    }
    void retime(double time,int next) {
        double elapsed=max(0.,time-start), cycle=floor(elapsed/period);
        start-=(next-period)*(cycle+min(1.,(elapsed-cycle*period)/(period-4)));
        period=next;
    }
    Point sample(double time,int mode) const {
        if(mode==0) return {};
        if(mode>1) return {mode==2?-.45f:.45f,0};
        double elapsed=max(0.,time-start);
        int n=int(elapsed/period);
        Point a=target(n),b=target(n+1);
        float t=sat(1-float((n+1)*period-elapsed)/4);
        float k=t*t*t*(t*(t*6-15)+10);
        float angle=(a.x+std::remainder(b.x-a.x,360.f)*k)*.0174532925f;
        float strength=mix(a.y,b.y,k)*(1+.12f*std::sin(time*.83)*std::sin(time*.29+1.3));
        return {std::sin(angle)*strength,std::cos(angle)*strength};
    }
};

struct Window {
    uintptr_t id;
    Rect bounds;
    bool hold;
};
struct Band {
    uintptr_t id=0;
    float x=0,base=0,width=0;
    vector<float> h;
    vector<unsigned char> exposed;
    void place(float left,float y,float w) {
        x=left; base=y; width=w;
        int n=max(1,int(std::ceil(w*.5f)));
        h.resize(n); exposed.assign(n,1);
    }
    int at(float px) const {return clamp(int((px-x)*.5f),0,int(h.size())-1);}
    float top(float px) const {return base-h[at(px)];}
    void add(int i,float amount) {
        for(int j=max(0,i-3);j<=min(int(h.size())-1,i+3);++j) {
            float limit=(id?14:24)*sat((min(j,int(h.size())-1-j)+.5f)/5);
            h[j]=min(limit,h[j]+amount*std::exp(-.38f*sq(float(i-j))));
        }
    }
    void settle(float dt) {
        for(size_t i=1;i<h.size();++i) {
            float d=h[i]-h[i-1], flow=(d-std::clamp(d,-.9f,.9f))*min(.38f,dt*4);
            h[i]-=flow; h[i-1]+=flow;
        }
    }
};
struct Particle { float x,y,dx,dy,r,alpha,depth,phase; };
struct Puff { float x,y,dx,dy,r,life,span; };
struct Cat {
    int outfit=0, side=0, pose=0;
    bool high=false, flip=false;
    float x=0,y=0,goal=0,wait=0,phase=0,hit=0,hop=0;
};
struct Climb {
    int who=-1, side=0;
    float time=0, stage=0, foot=0, head=0, lowY=0, highY=0;
    bool down=false;
};
struct Toss {
    int from=-1,to=-1;
    float time=0;
    Point ball;
};

class Scene {
    std::mt19937 rng;
    float rand01(){return (rng()>>8)*(1.f/16777216);}
    float range(float a,float b){return mix(a,b,rand01());}
    Particle newFlake(bool fill) {
        float d=rand01(), r=.68f+2.55f*d*d;
        if(d>.95f) r*=1.75f;
        return {range(0,w),fill?range(-5,h):-r,0,range(21,39)+55*d,
                r,range(.45f,.98f)*(d>.95f?.58f:1.f),d,range(0,6.28f)};
    }
    void spray(float x,float y,int count,float dx=0) {
        for(int i=0;i<count && puffs.size()<600;++i) {
            float t=range(.45f,1.1f);
            puffs.push_back({x,y,dx+range(-38,38),range(-52,12),range(.65f,2.65f),t,t});
        }
    }
    void dislodge(Band &b,float sign,float energy) {
        for(int i=0;i<int(b.h.size());++i){
            if(b.h[i]<.5f || !b.exposed[i]) continue;
            float loss=b.h[i]*energy*range(.55f,1);
            if(rand01()<loss*.18f) spray(b.x+2*i,b.base-b.h[i],2,sign*range(30,100));
            b.h[i]-=loss;
        }
    }
    void stepBand(Band &b,float dt,Point mouse) {
        b.settle(dt);
        if(mouse.x<b.x || mouse.x>b.x+b.width || mouse.y>b.base+5 || mouse.y<b.base-34) return;
        int c=b.at(mouse.x);
        if(!b.exposed[c] || mouse.y<b.top(mouse.x)-6) return;
        for(int j=max(0,c-11);j<=min(c+11,int(b.h.size())-1);++j) {
            float loss=min(b.h[j],dt*68*sat(1-sq(float(j-c)/12)));
            b.h[j]-=loss;
            if(rand01()<loss*.48f) spray(b.x+j*2,b.base-b.h[j],1,(j-c)*3);
        }
    }
    void coat(Band &b,float depth) {
        float ph=range(0,6);
        for(int i=0;i<int(b.h.size());++i) {
            float factor=.89f+.16f*std::sin(i*.047f+ph)+.13f*std::sin(i*.109f)+range(-.08f,.08f);
            b.h[i]=max(b.h[i],depth*factor*sat((min(i,int(b.h.size())-1-i)+.5f)/6));
        }
    }
    int trips=0, volleys=0;
    float nextTrip=1.6f,nextToss=6.7f;
    void resetCats() {
        cats.clear(); trip={}; toss={}; trips=volleys=0; nextTrip=1.6f;nextToss=6.7f;
        int count=min(opt.cats,max(0,int((w-88)/(120*scale))));
        for(int i=0;i<count;i++){
            Cat c; c.side=i%2; c.high=platforms && i>=2 && i<4;
            c.phase=range(0,6.28f); c.wait=.35f*i;
            float at=c.high?margin+length*.42f:(i<2?margin+length+45.f: w*(.12f+.062f*(i-4)));
            if(!platforms) at=w*(.5f+i/2)/(std::ceil(count*.5f)*2);
            c.x=c.goal=mirror(c.side,at);
            cats.push_back(c);
        }
    }
    void startTrip() {
        if(!platforms || cats.empty())return;
        int side=trips%2; bool down=(trips/2)%2!=0;
        for(int j=0;j<4;j++){
            int s=side^(j/2); bool d=down^(j&1);
            int high=0,who=-1; float best=1e9f;
            float head=mirror(s,margin+length-16);
            float foot=mirror(s,margin+length+12);
            for(int i=0;i<int(cats.size());++i) {
                auto& c=cats[i]; if(c.side!=s)continue;
                high+=c.high;
                if(c.high!=d)continue;
                float dist=std::abs(c.x-(d?head:foot));
                if(dist<best) {best=dist;who=i;}
            }
            if(who<0 || (!d && high>=max(1,int(length/(120*scale)))))continue;
            trip={who,s,0,0,foot,head,0,0,d}; ++trips; return;
        }
    }
    void startToss(){
        if(cats.size()<2)return;
        int a=volleys%cats.size(), b=(a+1)%cats.size();
        if(volleys%2)std::swap(a,b);
        toss={a,b,0,{}}; ++volleys;
    }
    float baseAt(bool high,int s,float x) const {
        if(high) return ledges[s].top(x);
        return opt.floor?ground.top(x):h;
    }
    // Give a newly arrived cat room instead of letting it stand on a companion.
    // Project each row onto available walking space, with a bounded step so the
    // cats move apart naturally. Leave the centre clear for the snowman.
    void makeRoom(float dt) {
        for(int side=0;side<2;++side)for(bool high:{false,true}) {
            int row[8], n=0;
            for(int i=0;i<int(cats.size());++i) {
                if(i==trip.who || cats[i].side!=side || cats[i].high!=high)continue;
                int j=n++;
                while(j && cats[row[j-1]].x>cats[i].x) {row[j]=row[j-1];--j;}
                row[j]=i;
            }
            if(!n)continue;
            float clear=55*scale;
            float l=high?margin+clear:clear;
            float r=high?margin+length-clear:w*.5f-(opt.friendOn?55.f:clear);
            if(side) {float tmp=w-r;r=w-l;l=tmp;}
            float gap=n>1?min(117*scale,(r-l)/(n-1)):0;
            float previous=l-gap;
            for(int j=0;j<n;++j){
                auto& c=cats[row[j]];
                float x=min(r-(n-1-j)*gap,max(c.x,previous+gap));
                float before=c.x;
                c.x+=clamp(x-before,-120*dt,120*dt);
                c.y+=baseAt(high,side,c.x)-baseAt(high,side,before);
                previous=x;
            }
        }
    }
    void moveCat(int i,float dt,Point mouse){
        Cat& c=cats[i];
        static constexpr int looks[]={0,1,2,6,5,3,4,7};
        c.outfit=opt.costumes==0?looks[i]:opt.costumes==1?i%3:opt.costumes==2?3+(i+int(age/24))%5:
                 opt.costumes==3?(i+int(age/15))%8:(i+opt.costumes-4)%8;
        c.hit=max(0.f,c.hit-dt); c.hop=max(0.f,c.hop-dt);
        bool pointerClose=sq(mouse.x-c.x)+sq(mouse.y-(c.y-25))<sq(105.f);
        bool busy=i==toss.from || i==toss.to;
        float x0=c.x;
        if(trip.who==i) {
            auto& t=trip;
            t.lowY=baseAt(false,c.side,t.foot)+2;
            t.highY=baseAt(true,c.side,t.head)+2;
            float start=t.down?t.head:t.foot;
            if(t.time==0 && std::abs(c.x-start)>1) {
                c.x+=clamp(start-c.x,-99*dt,99*dt);
                c.flip=c.x<x0;
            } else {
                t.time+=dt;
                float part=sat((t.time-.52f)/1.75f), u=t.down?1-part:part;
                t.stage=min(ease(t.time/.48f),ease((2.82f-t.time)/.50f));
                c.x=mix(t.foot,t.head,u);
                c.y=mix(t.lowY,t.highY,u)-1.9f*std::abs(std::sin(u*22));
                c.flip=(t.side==0)!=t.down;
                c.pose=part>0 && part<1?16+int(part*28)%8:0;
                if(t.time>=2.82f) {
                    c.high=!t.down; c.wait=0; c.goal=c.x;
                    spray(c.x,c.y,6);
                    trip={};nextTrip=age+range(4,8);
                }
                return;
            }
        } else if(!busy && !pointerClose && c.hit<=0) {
            c.wait-=dt;
            if(c.wait<=0 && std::abs(c.x-c.goal)<1){
                float inset=62*scale;
                float a=c.high?margin+inset:inset;
                float b=c.high?margin+length-inset:w*.5f-(opt.friendOn?62.f:8.f);
                c.goal=mirror(c.side,range(a,max(a,b)));
                c.wait=range(.75f,3.4f);
            }
            if(c.wait<=0) {
                float step=clamp(c.goal-c.x,-39*dt,39*dt);
                for(int j=0;j<int(cats.size());j++) {
                    Cat& other=cats[j];
                    if(j!=i && c.high==other.high && j!=trip.who &&
                       std::abs(other.x-c.x)<106*scale && (other.x-c.x)*step>0) {
                        c.goal=c.x; c.wait=.3f;step=0;break;
                    }
                }
                c.x+=step;
                if(std::abs(step)>.01f)c.flip=step<0;
            }
        }
        float travel=std::abs(c.x-x0);
        c.y=baseAt(c.high,c.side,c.x)+2;
        if(travel>.01f) {
            int old=int(c.phase); c.phase+=travel/3;
            c.pose=8+int(c.phase)%8;
            if(int(c.phase)!=old && int(c.phase)%4==0 && (c.high||opt.floor)) {
                Band& b=c.high?ledges[c.side]:ground;
                float &height=b.h[b.at(c.x)];
                if(height>2){height-=1.4f;spray(c.x,c.y,2);}
            }
        } else c.pose=int(age*4+i*3)%8;
        if(pointerClose && trip.who!=i){
            c.flip=mouse.x<c.x;
            c.pose=(sq(mouse.x-c.x)+sq(mouse.y-c.y+24)<sq(23.f))?25:(mouse.y<c.y-18?26:27);
        } else if(!travel && std::fmod(age+i*2.21f,4.7f)<.13f)c.pose=24;
        if(busy) {
            c.flip=c.x>cats[i==toss.from?toss.to:toss.from].x;
            if(i==toss.from && toss.time<.62f)c.pose=toss.time<.32f?28:29;
        }
        if(c.hit>0){ c.pose=30;c.y-=std::sin(c.hit*6.28f)*5; }
        if(c.hop>0){ c.pose=31;c.y-=std::sin(c.hop*6.28f)*12; }
        if(travel>.01f && rand01()<dt*.085f && trip.who!=i)c.hop=.5f;
    }

public:
    Options opt;
    float w,h,age=0,scale=.48f,margin=0,length=0;
    bool platforms=false;
    Band ground,ledges[2];
    vector<Band> windows;
    vector<Particle> flakes;
    vector<Puff> puffs;
    vector<Cat> cats;
    Climb trip;
    Toss toss;
    float mirror(int side,float x)const{return side?w-x:x;}
    Scene(float width,float height,uint32_t seed,Options settings):rng(seed),w(width),h(height){
        ground.place(0,h,w); configure(settings,true);
        if(opt.floor) coat(ground,3);
    }
    void configure(Options setting,bool init=false){
        bool reset=init || setting.roam!=opt.roam || setting.cats!=opt.cats || setting.size!=opt.size;
        opt=setting;
        if(!opt.floor)std::fill(ground.h.begin(),ground.h.end(),0);
        if(!opt.windows)windows.clear();
        if(!opt.play)toss={};
        scale=.38f+opt.size*.095f;
        margin=clamp(w*.05f,18.f,90.f); length=clamp(w*.165f,134.f,245.f);
        platforms=opt.roam && opt.cats>0 && w>=590 && h>300;
        if(reset){
            for(int s=0;s<2;s++){
                ledges[s]={};ledges[s].id=s+1;
                ledges[s].place(s?w-margin-length:margin,h-(opt.size==2?86:76),length);
                coat(ledges[s],7);
            }
            resetCats();
        }
        int count=int(clamp(w*h/1000000, .12f,8.f)*(opt.intensity==1?105:opt.intensity==2?238:440));
        if(int(flakes.size())>count)flakes.resize(count);
        while(int(flakes.size())<count)flakes.push_back(newFlake(true));
    }
    // Front-to-back order. Even an ineligible window can obscure the ones below.
    void track(const vector<Window>& stack){
        vector<Band> fresh;
        if(!opt.windows){windows.clear();return;}
        for(size_t k=0;k<stack.size();++k) {
            auto a=stack[k]; if(!a.hold)continue;
            float l=max(0.f,a.bounds.left+8),r=min(w,a.bounds.right-8),y=a.bounds.top;
            if(r-l<35 || y<3 || y>=h)continue;
            Band b; b.id=a.id;
            for(auto& prev:windows)if(prev.id==a.id){
                b=std::move(prev);
                float dx=l-b.x,dy=y-b.base,dist=std::sqrt(dx*dx+dy*dy);
                if(dist>3)dislodge(b,dx<0?-1:1,min(1.f,dist*.022f));
                break;
            }
            b.place(l,y,r-l);
            for(size_t j=0;j<k;j++){
                auto rect=stack[j].bounds;
                if(rect.bottom<y-16 || rect.top>y+1 || rect.left>=r || rect.right<=l) continue;
                for(int i=b.at(rect.left);i<=b.at(rect.right);++i)b.exposed[i]=0;
            }
            fresh.push_back(std::move(b));
        }
        windows=std::move(fresh);
    }
    void freshCoat() {
        if(opt.floor)coat(ground,13);
        if(platforms)for(auto& b:ledges)coat(b,9);
        for(auto& b:windows)coat(b,8);
    }
    void clearSnow(){
        auto clear=[&](Band& b){dislodge(b,1,.85f);std::fill(b.h.begin(),b.h.end(),0);};
        clear(ground);for(auto& b:windows)clear(b);
        if(platforms)for(auto& b:ledges)clear(b);
    }
    void ladderNow(){nextTrip=0;}
    void snowballNow(){nextToss=0;}
    void step(float dt,Point wind,Point mouse) {
        age+=dt;
        if(opt.floor)stepBand(ground,dt,mouse);
        if(platforms)for(auto& b:ledges)stepBand(b,dt,mouse);
        for(auto& b:windows)stepBand(b,dt,mouse);
        for(auto& f:flakes){
            float old=f.y;
            float flow=wind.x*150+12*std::sin(age*.43f)+14*std::sin(f.phase+age*.92f);
            f.dx+=(flow*(.55f+f.depth*.7f)-f.dx)*min(1.f,dt*2.4f);
            f.x+=f.dx*dt;f.y+=f.dy*dt*(1-wind.y*.82f);
            if(f.x<0)f.x+=w;
            if(f.x>=w)f.x-=w;
            auto lands=[&](Band& b){
                if(f.x<b.x || f.x>b.x+b.width || f.y<b.base-26 || old>b.base+1)return false;
                int i=b.at(f.x);
                if(!b.exposed[i] || old>b.base-b.h[i]+1 || f.y<b.base-b.h[i])return false;
                b.add(i,.42f+.15f*f.r);
                return true;
            };
            bool landed=false;
            if(f.depth>.14f){
                for(auto& b:windows)if(lands(b)){landed=true;break;}
                if(!landed && platforms)landed=lands(ledges[0])||lands(ledges[1]);
            }
            if(!landed && opt.floor)landed=lands(ground);
            if(landed || f.y>h+8)f=newFlake(false);
        }
        for(auto& p:puffs){
            p.life-=dt;p.dy+=dt*240;p.dx*=1-dt*.65f;p.x+=dt*p.dx;p.y+=dt*p.dy;
        }
        puffs.erase(std::remove_if(puffs.begin(),puffs.end(),[&](Puff p){return p.life<=0||p.y>h+6;}),puffs.end());
        if(trip.who<0 && toss.from<0){
            if(opt.roam && platforms && nextTrip<=age)startTrip();
            if(trip.who<0 && opt.play && nextToss<=age)startToss();
        }
        for(int i=0;i<int(cats.size());++i)moveCat(i,dt,mouse);
        makeRoom(dt);
        if(toss.from>=0){
            toss.time+=dt;
            auto& a=cats[toss.from]; auto& b=cats[toss.to];
            float u=sat((toss.time-.35f)/1.13f);
            toss.ball={mix(a.x+(a.flip?-16:16),b.x,u),mix(a.y-20,b.y-24,u)-u*(1-u)*308};
            if(u>=1){
                spray(b.x,b.y-24,22); b.hit=.5f;toss={};nextToss=age+range(6,11);
            }
        }
    }
};
} // namespace meezer
