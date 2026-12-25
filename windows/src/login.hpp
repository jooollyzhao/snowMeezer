// Per-user, visible Startup folder shortcut. Never create or repair it on launch.
#pragma once
#include <windows.h>
#include <shlobj.h>
#include <wrl/client.h>
#include <string>

namespace login {
using Microsoft::WRL::ComPtr;
using std::wstring;

enum class State { off, on, moved, conflict, unavailable };
constexpr wchar_t marker[]=L"snowMeezer · 登录时自动启动";

inline wstring executable() {
    wchar_t path[MAX_PATH];
    DWORD n=GetModuleFileNameW(nullptr,path,MAX_PATH);
    return n && n<MAX_PATH ? wstring(path,n) : wstring{};
}

inline wstring shortcut(bool createFolder=false) {
    PWSTR dir=nullptr;
    HRESULT hr=SHGetKnownFolderPath(FOLDERID_Startup,
        createFolder ? KF_FLAG_CREATE : KF_FLAG_DONT_VERIFY,nullptr,&dir);
    wstring path=SUCCEEDED(hr) ? wstring(dir)+L"\\snowMeezer.lnk" : wstring{};
    CoTaskMemFree(dir);
    return path;
}

struct Link {
    ComPtr<IShellLinkW> link;
    ComPtr<IPersistFile> file;
    bool open() {
        return SUCCEEDED(CoCreateInstance(CLSID_ShellLink,nullptr,CLSCTX_INPROC_SERVER,
                                         IID_PPV_ARGS(&link))) && SUCCEEDED(link.As(&file));
    }
};

inline State inspect(const wstring& path,const wstring& exe) {
    if(path.empty() || exe.empty())return State::unavailable;
    DWORD attr=GetFileAttributesW(path.c_str());
    if(attr==INVALID_FILE_ATTRIBUTES){
        DWORD error=GetLastError();
        return error==ERROR_FILE_NOT_FOUND || error==ERROR_PATH_NOT_FOUND ? State::off : State::unavailable;
    }
    if(attr&(FILE_ATTRIBUTE_DIRECTORY|FILE_ATTRIBUTE_REPARSE_POINT))return State::conflict;
    Link entry;
    if(!entry.open() || FAILED(entry.file->Load(path.c_str(),STGM_READ)))return State::unavailable;
    wchar_t description[256]{},target[MAX_PATH]{},args[256]{};
    if(FAILED(entry.link->GetDescription(description,256)) || wcscmp(description,marker)!=0 ||
       FAILED(entry.link->GetArguments(args,256)) || *args)return State::conflict;
    // Read the recorded path without launching the shell's search/repair UI.
    if(FAILED(entry.link->GetPath(target,MAX_PATH,nullptr,SLGP_RAWPATH)) || !*target)return State::unavailable;
    return CompareStringOrdinal(target,-1,exe.c_str(),-1,TRUE)==CSTR_EQUAL ? State::on : State::moved;
}

inline bool change(const wstring& path,const wstring& exe,State before,bool enable) {
    // Recheck after menu tracking or a confirmation dialog. Never replace a
    // shortcut created by the user or another application with the same name.
    if(inspect(path,exe)!=before)return false;
    if(!enable) {
        if(before!=State::on && before!=State::moved)return false;
        return DeleteFileW(path.c_str()) && inspect(path,exe)==State::off;
    }
    if(before!=State::off && before!=State::moved)return false;
    Link entry;
    return entry.open() && SUCCEEDED(entry.link->SetPath(exe.c_str())) &&
           SUCCEEDED(entry.link->SetDescription(marker)) &&
           SUCCEEDED(entry.file->Save(path.c_str(),TRUE)) && inspect(path,exe)==State::on;
}

inline void choose(HWND owner,State before) {
    if(before==State::conflict) {
        MessageBoxW(owner,L"启动文件夹里已有同名的 snowMeezer.lnk。请先检查它，原快捷方式已保留。",
                    L"开机自启动",MB_ICONINFORMATION);
        return;
    }
    bool enable=before==State::off;
    if(before==State::moved){
        int answer=MessageBoxW(owner,L"启动项指向另一个位置。要改用当前的 snowMeezer 吗？\n\n"
            L"选「是」更新位置，选「否」关闭开机自启动，选「取消」保留原设置。",
            L"开机自启动",MB_YESNOCANCEL|MB_DEFBUTTON3|MB_ICONQUESTION);
        if(answer!=IDYES && answer!=IDNO)return;
        enable=answer==IDYES;
    }
    if(before==State::unavailable || !change(shortcut(enable),executable(),before,enable))
        MessageBoxW(owner,L"无法更改启动项。请确认已将程序解压到固定位置，并检查当前用户的启动文件夹权限。",
                    L"开机自启动",MB_ICONWARNING);
}

// Called only by --self-test. Use an isolated, uniquely named temporary file.
inline bool checkShortcut() {
    wchar_t dir[MAX_PATH]{},name[40]{};
    DWORD len=GetTempPathW(MAX_PATH,dir);
    GUID id{};
    if(!len || len>=MAX_PATH || FAILED(CoCreateGuid(&id)) || !StringFromGUID2(id,name,40))return false;
    wstring path=wstring(dir)+L"雪团子 "+name+L".lnk",exe=executable();
    if(inspect(path,exe)!=State::off)return false;
    bool ok=change(path,exe,State::off,true) && inspect(path,exe)==State::on &&
        inspect(path,exe+L".new")==State::moved && !change(path,exe,State::off,true) &&
        change(path,exe,State::on,false) && inspect(path,exe)==State::off;
    if(!ok && inspect(path,exe)==State::on)DeleteFileW(path.c_str());
    return ok;
}
}
