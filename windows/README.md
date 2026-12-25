# 雪团子 · Windows

**[下载 Windows x64 预览版](https://github.com/jooollyzhao/snowMeezer/releases/download/windows-v1.1.3/snowMeezer-Windows-x64.zip)** · [发布说明与校验值](https://github.com/jooollyzhao/snowMeezer/releases/tag/windows-v1.1.3)

面向 Windows 10 22H2 / Windows 11 x64 的原生 Win32 桌面小程序。完整解压后双击 `snowMeezer.exe`，从任务栏通知区域的小猫图标打开菜单。详见[使用说明](使用说明.txt)。

**开机自启动默认关闭。** 在托盘菜单勾选后，程序会在当前用户的[启动文件夹](https://support.microsoft.com/en-us/windows/experience/startup-boot/configure-startup-applications-in-windows)里创建 `snowMeezer.lnk`。再次点击即可移除它。勾选反映本程序创建的快捷方式是否指向当前 EXE。若在 Windows 中另行禁用了启动项，请在系统的「启动应用」中检查。移动程序后可从新位置打开菜单更新路径。

![Windows 版模拟桌面演示](../media/windows.gif)

动画由本版的雪景和角色绘制代码生成，背景及任务栏为模拟画面。应用本身不替换墙纸，也不需要读取桌面截图。每个显示器独立显示，随机风向使用同一时钟。

## 实现

- [桌面窗口与托盘](src/desktop.cpp)使用每屏独立的透明窗口，鼠标点击穿过雪景。结合工作区与任务栏位置确定下沿，用 DWM 边界与窗口前后顺序计算可见的雪沿。
- [自启动](src/login.hpp)用 Windows Shell 快捷方式记录程序位置，只在用户选择时修改。遇到其他同名快捷方式时保留原文件。
- [积雪与角色动作](src/scene.hpp)处理风向、堆积、扫雪、窗口移动和猫咪的上下层路线。Windows 的任务栏往往横跨屏幕，木梯连接下沿与两侧雪台。
- [绘制](src/paint.hpp)使用预乘透明度，雪面采用与 Mac 版共用的颗粒纹理。角色帧、图标及纹理通过资源文件嵌入 EXE。
- 本版专注于降雪。暂不包含 Mac 版的墙纸地形、其他天气、小组件和选择框积雪。

## 构建与测试

在装有 64 位 MinGW-w64 的 Bash 环境中，从仓库根目录运行以下命令。Mac 或 Linux 可用 x86_64-w64-mingw32 工具链交叉编译。模拟测试需要本机 C++17 编译器，打包还需要 Python 3。

~~~sh
cd windows
./tests/run.sh
./build.sh
./package.sh
~~~

生成的程序和下载包位于 build 目录。在 Windows 图形会话中可以使用 PowerShell 检查嵌入素材、透明窗口和首帧绘制。

~~~powershell
$p = Start-Process .\build\snowMeezer.exe -ArgumentList '--self-test' -PassThru -Wait
$p.ExitCode
~~~

退出码 0 表示通过。测试也会在临时目录里检查快捷方式的创建、读取、位置变化和移除，失败时返回 11。测试不会修改实际启动文件夹，也不覆盖重新登录、手动操作托盘、实际任务栏布局或长时间运行。

仓库已经附带绘制好的角色帧。变更 Mac 版角色绘图代码后，可以在 macOS 上运行 tools/bake.sh 更新。tools/demo.sh 使用同一份绘制代码和 FFmpeg 输出演示。许可与原画署名详见 [NOTICES.txt](NOTICES.txt) 和[主仓库许可](../LICENSE)。
