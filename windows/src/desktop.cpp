// Native Windows shell. All user-visible overlay windows are passive and click-through.
#define NOMINMAX
#define WIN32_LEAN_AND_MEAN
#define _WIN32_WINNT 0x0a00
#include <windows.h>
#include <shellapi.h>
#include <shlobj.h>
#include <shellscalingapi.h>
#include <dwmapi.h>
#include <wincodec.h>
#include <wrl/client.h>
#include <chrono>
#include <cstring>
#include <memory>
#include <stdexcept>
#include <string>
#include "paint.hpp"
#include "login.hpp"

using namespace meezer;
using Microsoft::WRL::ComPtr;
using std::wstring;
namespace {
constexpr wchar_t title[]=L"snowMeezer · 雪团子";
constexpr wchar_t controlClass[]=L"snowMeezer.Tray.113";
constexpr wchar_t layerClass[]=L"snowMeezer.Snow.113";
constexpr UINT TrayEvent=WM_APP+1;
const UINT explorerRestart=RegisterWindowMessageW(L"TaskbarCreated");
HINSTANCE instance;
HWND controller;
NOTIFYICONDATAW icon{};
Options options;
Wind wind{0};
Assets resources;
bool paused=false, rebuild=false, trayReady=false;
wstring settingsFile;
using Clock=std::chrono::steady_clock;
const auto epoch=Clock::now();
double seconds(){return std::chrono::duration<double>(Clock::now()-epoch).count();}

void settings(bool save) {
    if(settingsFile.empty())return;
    auto field=[&](const wchar_t* name,auto& v,int low,int high){
        if(save)WritePrivateProfileStringW(L"Snow",name,std::to_wstring(int(v)).c_str(),settingsFile.c_str());
        else v=clamp(int(GetPrivateProfileIntW(L"Snow",name,int(v),settingsFile.c_str())),low,high);
    };
    field(L"Intensity",options.intensity,1,3);field(L"Opacity",options.opacity,10,100);
    field(L"Cats",options.cats,0,8);field(L"Size",options.size,0,2);
    field(L"Costumes",options.costumes,0,11);field(L"Wind",options.wind,0,3);
    field(L"Period",options.period,10,45);
    if(options.period!=10 && options.period!=45)options.period=20;
    field(L"Floor",options.floor,0,1);field(L"Windows",options.windows,0,1);
    field(L"Snowman",options.friendOn,0,1);field(L"Ladders",options.roam,0,1);
    field(L"Snowballs",options.play,0,1);field(L"HideFullScreen",options.hideFull,0,1);
}

void check(HRESULT hr){if(FAILED(hr))throw std::runtime_error("WIC");}
Image embeddedPNG(int id,int width,int height) {
    HRSRC entry=FindResourceW(instance,MAKEINTRESOURCEW(id),RT_RCDATA);
    if(!entry)throw std::runtime_error("resource");
    auto data=static_cast<BYTE*>(LockResource(LoadResource(instance,entry)));
    if(!data)throw std::runtime_error("missing data");
    ComPtr<IWICImagingFactory> factory;
    ComPtr<IWICStream> input;
    ComPtr<IWICBitmapDecoder> decoder;
    ComPtr<IWICBitmapFrameDecode> frame;
    ComPtr<IWICFormatConverter> converter;
    check(CoCreateInstance(CLSID_WICImagingFactory,nullptr,CLSCTX_INPROC_SERVER,IID_PPV_ARGS(&factory)));
    check(factory->CreateStream(&input));
    check(input->InitializeFromMemory(data,SizeofResource(instance,entry)));
    check(factory->CreateDecoderFromStream(input.Get(),nullptr,WICDecodeMetadataCacheOnLoad,&decoder));
    check(decoder->GetFrame(0,&frame));
    UINT w=0,h=0;check(frame->GetSize(&w,&h));
    if(w!=UINT(width)||h!=UINT(height))throw std::runtime_error("image size");
    check(factory->CreateFormatConverter(&converter));
    check(converter->Initialize(frame.Get(),GUID_WICPixelFormat32bppPBGRA,WICBitmapDitherTypeNone,nullptr,0,WICBitmapPaletteTypeCustom));
    Image image{width,height,vector<Pixel>(w*h)};
    check(converter->CopyPixels(nullptr,w*4,w*h*4,reinterpret_cast<BYTE*>(image.data.data())));
    return image;
}

bool named(HWND window,std::initializer_list<const wchar_t*> names){
    wchar_t text[128]={};GetClassNameW(window,text,128);
    for(auto name:names)if(wcscmp(text,name)==0)return true;
    return false;
}
bool shell(HWND hwnd){
    return named(hwnd,{L"Progman",L"WorkerW",L"Shell_TrayWnd",L"Shell_SecondaryTrayWnd",
        L"Windows.UI.Core.CoreWindow.ToolTip",L"tooltips_class32",L"SysShadow",layerClass,controlClass});
}
struct Monitor {
    RECT full{},area{};
    float dpi=1;
    bool operator==(const Monitor& b)const {
        return EqualRect(&area,&b.area)&&EqualRect(&full,&b.full)&&dpi==b.dpi;
    }
};
BOOL CALLBACK getMonitor(HMONITOR handle,HDC,LPRECT,LPARAM data) {
    MONITORINFO info{};info.cbSize=sizeof(info);
    if(!GetMonitorInfoW(handle,&info))return TRUE;
    UINT dx=96,dy=96;
    if(FAILED(GetDpiForMonitor(handle,MDT_EFFECTIVE_DPI,&dx,&dy)))dx=96;
    auto area=info.rcWork;
    // Auto-hide bars may reserve only one or two pixels in the work area.
    for(auto cls:{L"Shell_TrayWnd",L"Shell_SecondaryTrayWnd"}){
        HWND bar=nullptr;
        while((bar=FindWindowExW(nullptr,bar,cls,nullptr))){
            RECT r{},cut{};
            if(!IsWindowVisible(bar)||!GetWindowRect(bar,&r)||!IntersectRect(&cut,&r,&info.rcMonitor))continue;
            if(cut.bottom==info.rcMonitor.bottom && cut.right-cut.left>(area.right-area.left)*.65 &&
               cut.bottom-cut.top>8 && cut.bottom-cut.top<250*int(dx)/96)
                area.bottom=min(area.bottom,cut.top);
        }
    }
    if(area.right-area.left>120 && area.bottom-area.top>120)
        reinterpret_cast<vector<Monitor>*>(data)->push_back({info.rcMonitor,area,dx/96.f});
    return TRUE;
}
bool bounds(HWND hwnd,RECT& r) {
    return SUCCEEDED(DwmGetWindowAttribute(hwnd,DWMWA_EXTENDED_FRAME_BOUNDS,&r,sizeof r)) || GetWindowRect(hwnd,&r);
}
bool fullScreen(const Monitor& m) {
    HWND fg=GetForegroundWindow();RECT r{};
    if(!fg || shell(fg)||IsIconic(fg)||!bounds(fg,r))return false;
    if(IsZoomed(fg) && (GetWindowLongPtrW(fg,GWL_STYLE)&WS_CAPTION)==WS_CAPTION)return false;
    return r.left<=m.full.left+1 && r.right>=m.full.right-1 && r.top<=m.full.top+1 && r.bottom>=m.full.bottom-1;
}
struct Visible { HWND hwnd; RECT rect; bool hold; };
BOOL CALLBACK getWindow(HWND win,LPARAM data) {
    if(!IsWindowVisible(win)||IsIconic(win)||shell(win))return TRUE;
    auto ex=GetWindowLongPtrW(win,GWL_EXSTYLE);
    if(ex&WS_EX_TRANSPARENT)return TRUE;
    DWORD cloaked=0; RECT r{};
    if((SUCCEEDED(DwmGetWindowAttribute(win,DWMWA_CLOAKED,&cloaked,sizeof cloaked))&&cloaked)
        || !bounds(win,r)||r.right-r.left<30||r.bottom-r.top<12)return TRUE;
    auto& list=*reinterpret_cast<vector<Visible>*>(data);
    bool holds=!(ex&(WS_EX_TOOLWINDOW|WS_EX_NOACTIVATE)) && !IsZoomed(win)
        && !named(win,{L"#32768",L"XamlExplorerHostIslandWindow",L"Windows.UI.Core.CoreWindow"})
        && r.right-r.left>=100 && r.bottom-r.top>=50;
    list.push_back({win,r,holds});
    return list.size()<160;
}

LRESULT CALLBACK passive(HWND hwnd,UINT msg,WPARAM w,LPARAM l){
    if(msg==WM_NCHITTEST)return HTTRANSPARENT;
    if(msg==WM_MOUSEACTIVATE)return MA_NOACTIVATE;
    if(msg==WM_ERASEBKGND)return 1;
    if(msg==WM_DPICHANGED)rebuild=true;
    if(msg==WM_CLOSE)return 0;
    return DefWindowProcW(hwnd,msg,w,l);
}

struct Display {
    Monitor m;
    int width,height;
    Scene scene;
    HWND window=nullptr; HDC dc=nullptr; HBITMAP bitmap=nullptr;
    HGDIOBJ old=nullptr; Pixel* pixels=nullptr;
    bool hidden=true;
    Display(Monitor mon,unsigned seed):m(mon), width(m.area.right-m.area.left),height(m.area.bottom-m.area.top),
        scene(width/m.dpi,height/m.dpi,seed,options) {}
    Display(const Display&)=delete;
    void open(){
        window=CreateWindowExW(WS_EX_TOPMOST|WS_EX_TOOLWINDOW|WS_EX_LAYERED|WS_EX_TRANSPARENT|WS_EX_NOACTIVATE,
            layerClass,L"",WS_POPUP,m.area.left,m.area.top,width,height,nullptr,nullptr,instance,nullptr);
        if(!window)throw std::runtime_error("overlay");
        dc=CreateCompatibleDC(nullptr);
        BITMAPINFO info{};
        auto& hdr=info.bmiHeader;
        hdr.biSize=sizeof(hdr);hdr.biWidth=width;hdr.biHeight=-height;hdr.biPlanes=1;
        hdr.biBitCount=32;hdr.biCompression=BI_RGB;
        bitmap=CreateDIBSection(dc,&info,DIB_RGB_COLORS,reinterpret_cast<void**>(&pixels),nullptr,0);
        if(!dc||!bitmap||!pixels)throw std::runtime_error("bitmap");
        old=SelectObject(dc,bitmap);
    }
    ~Display(){
        if(window)DestroyWindow(window);
        if(old)SelectObject(dc,old);
        if(bitmap)DeleteObject(bitmap);
        if(dc)DeleteDC(dc);
    }
    void hide(){if(!hidden){ShowWindow(window,SW_HIDE);hidden=true;}}
    void track(const vector<Visible>& stack) {
        vector<Window> local;
        for(auto v:stack) {
            RECT cut{};if(!IntersectRect(&cut,&m.area,&v.rect))continue;
            auto r=v.rect;
            local.push_back({reinterpret_cast<uintptr_t>(v.hwnd),
                {(r.left-m.area.left)/m.dpi,(r.top-m.area.top)/m.dpi,
                 (r.right-m.area.left)/m.dpi,(r.bottom-m.area.top)/m.dpi},v.hold});
        }
        scene.track(local);
    }
    bool draw(float dt,Point flow,POINT mouse){
        if(paused || (options.hideFull && fullScreen(m))){hide();return true;}
        scene.step(dt,flow,{(mouse.x-m.area.left)/m.dpi,(mouse.y-m.area.top)/m.dpi});
        std::memset(pixels,0,size_t(width)*height*4);
        Canvas{pixels,width,height,m.dpi,resources}.draw(scene);
        POINT to{m.area.left,m.area.top},from{};
        SIZE size{width,height};BLENDFUNCTION blend{AC_SRC_OVER,0,255,AC_SRC_ALPHA};
        if(!UpdateLayeredWindow(window,nullptr,&to,&size,dc,&from,0,&blend,ULW_ALPHA))return false;
        if(hidden){ShowWindow(window,SW_SHOWNOACTIVATE);hidden=false;}
        return true;
    }
};
vector<std::unique_ptr<Display>> displays;
vector<Monitor> previous;
void syncDisplays(){
    vector<Monitor> monitors;
    EnumDisplayMonitors(nullptr,nullptr,getMonitor,reinterpret_cast<LPARAM>(&monitors));
    if(monitors==previous && !rebuild)return;
    rebuild=false;
    vector<std::unique_ptr<Display>> fresh;
    for(auto m:monitors){
        auto d=std::make_unique<Display>(m,wind.seed+unsigned(fresh.size()*1667));
        d->open();fresh.push_back(std::move(d));
    }
    displays.swap(fresh);previous=std::move(monitors);
}
bool tick(){
    static double last=seconds(),nextScan=0,nextWindows=0;
    double now=seconds();
    auto dt=clamp(float(now-last),.001f,.065f);last=now;
    if(paused)return true;
    if(now>=nextScan||rebuild){syncDisplays();nextScan=now+1.0;nextWindows=0;}
    if(options.windows && now>=nextWindows) {
        vector<Visible> stack;
        EnumWindows(getWindow,reinterpret_cast<LPARAM>(&stack));
        for(auto& d:displays)d->track(stack);
        nextWindows=now+.085;
    }
    POINT pt{-99999,-99999};GetCursorPos(&pt);
    Point flow=wind.sample(now,options.wind);
    bool ok=true;
    for(auto& d:displays)if(!d->draw(dt,flow,pt))ok=false;
    return ok;
}
bool addIcon(){
    icon.cbSize=sizeof icon;icon.hWnd=controller;icon.uID=1;
    icon.uFlags=NIF_ICON|NIF_MESSAGE|NIF_TIP;icon.uCallbackMessage=TrayEvent;
    icon.hIcon=LoadIconW(instance,MAKEINTRESOURCEW(101));
    lstrcpynW(icon.szTip,L"snowMeezer · 雪团子  |  点击设置",128);
    return (trayReady=Shell_NotifyIconW(NIM_ADD,&icon)!=FALSE);
}

enum Cmd { Pause=1, Coat,Clear, Ground,Windows,Friend,Roam,Play,HideFull,Ladder,Ball,About,Quit,Login,
           Count=100,Size=120,Dress=140,Intensity=160,Opacity=180,Breeze=200,Period=220 };
constexpr int intervals[]={10,20,45};
void command(int id){
    if(!id)return;
    if(id==Quit){DestroyWindow(controller);return;}
    if(id==About){
        MessageBoxW(controller,L"snowMeezer 1.1.3  ·  Windows x64\n\n"
            L"暹罗猫与蓝围巾雪人原画  @Jemua就是芥末啦\n小红书号 4970096268\n\n"
            L"雪景参考 Snowhush，爬梯灵感来自 SnowTale。\n仅供非商业使用，详见随附的 NOTICES.txt。",title,MB_OK);return;
    }
    if(id==Pause){
        paused=!paused;
        if(paused)for(auto& d:displays)d->hide();
        SetTimer(controller,1,paused?1000:33,nullptr);
        return;
    }
    if(id==Coat||id==Clear||id==Ladder||id==Ball){
        for(auto& d:displays){
            if(id==Coat)d->scene.freshCoat();
            if(id==Clear)d->scene.clearSnow();
            if(id==Ladder)d->scene.ladderNow();
            if(id==Ball)d->scene.snowballNow();
        }
        return;
    }
    if(id==Ground)options.floor=!options.floor;
    if(id==Windows)options.windows=!options.windows;
    if(id==Friend)options.friendOn=!options.friendOn;
    if(id==Roam)options.roam=!options.roam;
    if(id==Play)options.play=!options.play;
    if(id==HideFull)options.hideFull=!options.hideFull;
    if(id>=Count && id<=Count+8)options.cats=id-Count;
    if(id>=Size && id<=Size+2)options.size=id-Size;
    if(id>=Dress && id<=Dress+11)options.costumes=id-Dress;
    if(id>=Intensity && id<=Intensity+2)options.intensity=id-Intensity+1;
    if(id>=Opacity && id<=Opacity+3)options.opacity=40+20*(id-Opacity);
    if(id>=Breeze && id<=Breeze+3){
        options.wind=id-Breeze;
        if(options.wind==1)wind.start=seconds();
    }
    if(id>=Period && id<=Period+2){
        options.period=intervals[id-Period];
        wind.retime(seconds(),options.period);
    }
    for(auto& d:displays)d->scene.configure(options);
    settings(true);
}
void menu(){
    POINT pt;GetCursorPos(&pt);
    auto root=CreatePopupMenu();
    auto item=[](HMENU m,int id,const wchar_t* text,bool mark=false,bool enabled=true){
        AppendMenuW(m,MF_STRING|(mark?MF_CHECKED:0)|(enabled?0:MF_GRAYED),id,text);
    };
    auto sub=[](HMENU parent,const wchar_t* label){
        HMENU child=CreatePopupMenu();AppendMenuW(parent,MF_POPUP,reinterpret_cast<UINT_PTR>(child),label);return child;
    };
    auto sep=[](HMENU m){AppendMenuW(m,MF_SEPARATOR,0,nullptr);};
    auto group=[&](HMENU m,int base,int selected,std::initializer_list<const wchar_t*> labels){
        int i=0;for(auto label:labels){item(m,base+i,label,i==selected);++i;}
    };
    item(root,Pause,paused?L"继续下雪":L"暂停并隐藏");
    item(root,Coat,L"快铺一层雪");item(root,Clear,L"清除积雪");sep(root);
    group(sub(root,L"降雪强度"),Intensity,options.intensity-1,{L"小雪",L"中雪",L"大雪"});
    group(sub(root,L"雪花不透明度"),Opacity,options.opacity%20?-1:(options.opacity-40)/20,{L"40%",L"60%",L"80%",L"100%"});
    HMENU windMenu=sub(root,L"风向");
    group(windMenu,Breeze,options.wind,{L"微风",L"随机",L"向左",L"向右"});
    HMENU interval=sub(windMenu,L"随机换向间隔");
    for(int i=0;i<3;++i)item(interval,Period+i,(std::to_wstring(intervals[i])+L" 秒").c_str(),options.period==intervals[i]);
    auto surfaces=sub(root,L"积雪位置");
    item(surfaces,Ground,L"任务栏或屏幕底边",options.floor);
    item(surfaces,Windows,L"窗口上沿",options.windows);
    HMENU cats=sub(root,L"暹罗猫和雪人");
    HMENU n=sub(cats,L"猫咪总数（每屏）");
    item(n,Count,L"收起猫咪",options.cats==0);
    for(int i=1;i<=8;i++)item(n,Count+i,(std::to_wstring(i)+L" 只").c_str(),options.cats==i);
    group(sub(cats,L"猫咪大小"),Size,options.size,{L"小巧",L"标准",L"大一点"});
    group(sub(cats,L"猫咪换装"),Dress,options.costumes,{L"每只穿不同的",L"冬日三件套",L"万圣节五套轮换",L"全部八套轮换",L"蓝围巾领队",L"圣诞帽领队",L"小驯鹿领队",L"小巫师领队",L"小幽灵领队",L"骷髅领队",L"吸血鬼领队",L"小死神领队"});
    sep(cats);
    item(cats,Friend,L"蓝围巾雪人",options.friendOn);
    item(cats,Roam,L"两侧雪台与木梯",options.roam);
    item(cats,Ladder,L"现在搭梯子",false,options.roam&&options.cats>0);
    item(cats,Play,L"猫咪打雪仗",options.play);
    item(cats,Ball,L"现在扔个雪球",false,options.play&&options.cats>1);
    item(root,HideFull,L"全屏时隐藏",options.hideFull);
    auto startup=login::inspect(login::shortcut(),login::executable());
    item(root,Login,startup==login::State::moved ? L"开机自启动（位置已变更）…" :
         startup==login::State::conflict ? L"开机自启动（同名快捷方式）…" :
         startup==login::State::unavailable ? L"开机自启动（无法读取）…" :
         L"开机自启动",startup==login::State::on);
    sep(root);
    item(root,About,L"关于 snowMeezer");item(root,Quit,L"退出");
    SetForegroundWindow(controller);
    int selected=TrackPopupMenu(root,TPM_RETURNCMD|TPM_NONOTIFY|TPM_RIGHTBUTTON,pt.x,pt.y,0,controller,nullptr);
    PostMessageW(controller,WM_NULL,0,0);
    DestroyMenu(root);
    if(selected==Login)login::choose(controller,startup);
    else command(selected);
}
LRESULT CALLBACK handler(HWND hwnd,UINT msg,WPARAM wp,LPARAM lp){
    if(msg==explorerRestart){trayReady=false;addIcon();rebuild=true;return 0;}
    switch(msg){
        case WM_DISPLAYCHANGE:case WM_SETTINGCHANGE:case WM_DPICHANGED:rebuild=true;return 0;
        case WM_TIMER:
            if(wp==1 && trayReady){
                try {tick();}catch(...){DestroyWindow(hwnd);}
            } else if(wp==2 && !trayReady){
                // On sign-in Explorer may start after this process.
                static int attempts=0;
                if(addIcon())attempts=0;
                else if(++attempts>=30)DestroyWindow(hwnd);
            }
            return 0;
        case TrayEvent:
            if(lp==WM_LBUTTONUP||lp==WM_RBUTTONUP||lp==WM_CONTEXTMENU)menu();
            return 0;
        case WM_DESTROY:Shell_NotifyIconW(NIM_DELETE,&icon);PostQuitMessage(0);return 0;
    }
    return DefWindowProcW(hwnd,msg,wp,lp);
}
int run(bool test) {
    WNDCLASSW cls{};cls.hInstance=instance;cls.lpfnWndProc=passive;cls.lpszClassName=layerClass;
    if(!RegisterClassW(&cls))return 1;
    cls.lpfnWndProc=handler;cls.lpszClassName=controlClass;cls.hIcon=LoadIconW(instance,MAKEINTRESOURCEW(101));
    if(!RegisterClassW(&cls))return 2;
    controller=CreateWindowExW(WS_EX_TOOLWINDOW,controlClass,title,WS_OVERLAPPED,0,0,0,0,nullptr,nullptr,instance,nullptr);
    if(!controller)return 3;
    resources.cast=embeddedPNG(201,2560,2448);
    resources.loadGrain(embeddedPNG(202,1024,256));
    wind.seed=GetTickCount();
    if(test){
        if(!login::checkShortcut())return 11;
        options.hideFull=false;
        syncDisplays();
        if(displays.empty())return 4;
        for(auto& d:displays){
            d->scene.freshCoat();
            if(!d->draw(.03f,{},POINT{-100,-100}))return 5;
            if(SendMessageW(d->window,WM_NCHITTEST,0,0)!=HTTRANSPARENT)return 6;
            d->hide();
        }
        DestroyWindow(controller);return 0;
    }
    PWSTR dir=nullptr;
    if(SUCCEEDED(SHGetKnownFolderPath(FOLDERID_LocalAppData,0,nullptr,&dir))){
        wstring base=wstring(dir)+L"\\snowMeezer";CoTaskMemFree(dir);
        CreateDirectoryW(base.c_str(),nullptr);
        settingsFile=base+L"\\settings.ini";
    }
    settings(false);wind.period=options.period;
    addIcon();
    if(!SetTimer(controller,1,33,nullptr))return 8;
    if(!SetTimer(controller,2,1000,nullptr))return 7;
    MSG msg{};
    while(GetMessageW(&msg,nullptr,0,0)>0){TranslateMessage(&msg);DispatchMessageW(&msg);}
    return 0;
}
}
int WINAPI wWinMain(HINSTANCE h,HINSTANCE,PWSTR args,int){
    instance=h;
    SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
    bool test=wcscmp(args,L"--self-test")==0;
    HANDLE single=CreateMutexW(nullptr,FALSE,test?nullptr:L"Local\\snowMeezer.Windows.Tray");
    if(single && GetLastError()==ERROR_ALREADY_EXISTS){CloseHandle(single);return 0;}
    HRESULT hr=CoInitializeEx(nullptr,COINIT_APARTMENTTHREADED);
    int code=9;
    try {if(SUCCEEDED(hr))code=run(test);}catch(...){code=10;}
    displays.clear();
    if(IsWindow(controller))DestroyWindow(controller);
    if(SUCCEEDED(hr))CoUninitialize();
    if(single)CloseHandle(single);
    if(code && !test)MessageBoxW(nullptr,L"无法启动雪景，请检查 Windows 桌面和通知区域是否可用。",title,MB_ICONERROR);
    return code;
}
