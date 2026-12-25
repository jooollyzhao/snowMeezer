# 雪团子 · snowMeezer

雪落在窗口上沿，也在 Mac 的 Dock 或 Windows 的任务栏上堆起一排小雪坡。小猫搭起木梯，爬上去打雪仗。把鼠标往猫咪身边挪一挪，它会抬头看你。

**[下载 Mac 免安装版](https://github.com/jooollyzhao/snowMeezer/releases/latest/download/snowMeezer-macOS-Universal.zip)**　·　**[下载 Windows x64 预览版](https://github.com/jooollyzhao/snowMeezer/releases/download/windows-v1.1.3/snowMeezer-Windows-x64.zip)**　·　[版本记录](https://github.com/jooollyzhao/snowMeezer/releases)

**原画与改绘**　暹罗猫与蓝围巾雪人的原画署名为 **@Jemua就是芥末啦**（小红书号 4970096268）。snowMeezer 是基于这组插画的非商业二次创作。[查看原画与代码来源](#原画与动画)

## 开机自启动

从 1.1.3 起，两个版本都可以在当前用户登录后自动打开，**默认关闭**。点击 Mac 菜单栏的雪花，或 Windows 通知区域的小猫，直接勾选「开机自启动」。再次点击即可关闭。只选「退出」会保留下次登录时的启动设置。

在 Mac 上，若菜单显示「待允许」，点击它即可前往系统设置中的「登录项」。在 Windows 上，请先把解压后的文件夹放在固定位置。移动程序后，打开新位置的程序，再点「开机自启动」即可更新快捷方式。

## Windows · 任务栏上的雪台

<p align="center">
  <img src="media/windows.gif" width="824" alt="暹罗猫在 Windows 任务栏上沿和左右两座雪台之间搭梯子、打雪仗，蓝围巾雪人站在中间。">
</p>

*雪景和角色动画由 Windows 版绘制代码生成，背景与任务栏为模拟桌面。*

面向 **Windows 10 22H2 和 Windows 11 x64**。完整解压 ZIP，双击 `snowMeezer.exe`，点击任务栏通知区域里的小猫图标，选「快铺一层雪」。用鼠标扫过窗口上沿，或拖一下窗口，就能看到雪粉落下来。

任务栏通常占满屏幕宽度，所以两侧各加了一座小雪台。猫咪会在任务栏上沿和雪台之间架梯往返。每屏默认六只，最多八只。想让它们都在下沿散步，可以在「暹罗猫和雪人」里关掉「两侧雪台与木梯」。

预览版未签名，已完成交叉编译和动画模拟测试，尚未在 Windows 实机验证。当前只做降雪，暂不含墙纸景深、墙纸积雪及其他天气。[使用和构建说明](windows/README.md) · [发布说明与校验值](https://github.com/jooollyzhao/snowMeezer/releases/tag/windows-v1.1.3)

## Mac · Dock 上的第一场雪

<p align="center">
  <img src="media/first-snow.gif" width="824" alt="六只手绘暹罗猫在雪地和 Dock 上活动。小巫师从左侧搭梯子爬上去，小驯鹿从右侧爬下来。">
</p>

*演示使用 snowMeezer 1.1.0 的雪景与角色动画。背景、日历、时钟和 Dock 为模拟桌面。实际使用时，你的墙纸和窗口会保留原样。*

需要 **macOS 14 或更高版本**，支持 Apple 芯片和 Intel Mac，需要 Metal。解压 ZIP，把 `snowMeezer.app` 拖进「应用程序」，双击打开。它住在屏幕右上角的雪花菜单里。

点一下 **「快铺一层雪」**，再拖一拖积了雪的窗口。用指针从窗口顶端扫过，雪会跟着散落。想让工作区清爽一点，在「设置」里勾选「在窗口后面」，或者在「积雪位置」里只留下喜欢的地方。

| 想做什么 | 打开雪花菜单 |
| --- | --- |
| 让风隔一会儿换方向 | 风 → 随机 → 换向间隔 |
| 看小猫架木梯 | 暹罗猫和雪人 → 现在搭梯子 |
| 让它们打雪仗 | 暹罗猫和雪人 → 现在扔个雪球 |
| 增减猫咪 | 暹罗猫和雪人 → 猫咪总数 |
| 只留下雪景 | 选「收起猫咪」，再关掉「程序坞上的蓝围巾雪人」 |
| 暂时收起整个画面 | 暂停并隐藏 |

## 雪地里的八套装扮

![三套冬装、蓝围巾雪人和五套万圣节装扮](media/cast.png)

默认六只，最多八只。这个数包含在屏幕底边散步的猫和在 Dock 上玩雪的猫。选「猫咪换装」→「每只穿不同的」，再选八只，就能一次见到所有造型。蓝围巾雪人可以单独开关。

在 Mac 上，猫咪需要**屏幕底部的横向 Dock**。如果用的是自动隐藏，把指针移到屏幕下沿让 Dock 出现。猫咪和梯子需要两侧留有落脚的地方，空间不足时会减少出场数量或暂停搭梯子。可以先把「猫咪大小」调成「小巧」。

## Mac 使用说明

雪花和猫咪会让鼠标点击穿过。墙纸景深在 Mac 本机计算。积雪位置可分别选择屏幕底边、程序坞、窗口、小组件、墙纸和桌面选择框。默认在全屏应用中隐藏。

接了多块显示器时，Dock 换到另一块屏幕，原屏上的 Dock 积雪和角色会一起收起。普通窗口上沿和屏幕底边的积雪独立保留。

部分航拍或轮换墙纸只向应用提供系统默认图片。遇到这种情况，snowMeezer 会在对应屏幕上跳过墙纸积雪和景深，避免把另一张图的山脊画在桌面上。飘雪、窗口和 Dock 积雪照常工作。换回可识别的静态图片后，应用会按原有设置恢复墙纸效果。

开启「随机」后，风向默认每 20 秒换一次，其中最后 4 秒平滑转向。可以改成 10 秒或 45 秒，重启后会记住选择。所有屏幕同步换向。拖动风向盘可以随时切回手动。

应用采用本地签名，未经 Apple 公证。程序坞和窗口定位使用部分 macOS 私有接口，系统更新后定位效果可能变化。下载后可在[发布页](https://github.com/jooollyzhao/snowMeezer/releases/latest)核对 ZIP 的 SHA-256 校验值。

## 自己构建

**Windows** 使用 C++17 和 MinGW-w64，仓库已附带角色动画帧。参见 [Windows 构建与测试](windows/README.md#构建与测试)。

在 Mac 上安装 Xcode 命令行工具后，从仓库根目录运行以下命令。编译所需的深度模型和纹理已经放在 `mac/Resources` 中。

```sh
cd mac
./build.sh --release
open build/snowMeezer.app
```

生成的通用包位于 `mac/build/snowMeezer-macOS-Universal.zip`。在 `mac` 目录下编译本机测试版后，`--check-login-item` 用模拟服务检查菜单，不会改变实际登录项。`--journeys` 测试五种屏幕与程序坞宽度组合。`--studio` 需要图形桌面和 Metal，会把角色图和演示帧写入当前目录。

```sh
./build.sh --test
./build/snowMeezer-Test.app/Contents/MacOS/snowMeezer --check-login-item
./build/snowMeezer-Test.app/Contents/MacOS/snowMeezer --check-dock
./build/snowMeezer-Test.app/Contents/MacOS/snowMeezer --journeys
./build/snowMeezer-Test.app/Contents/MacOS/snowMeezer --studio
```

## 原画与动画

原画署名来自《大雪》插画的落款和系列图水印。猫咪的脸部特征、冬装和万圣节造型均来自这组插画。按项目维护者了解的原作者使用说明，本项目遵循**非商用、可二改**的范围制作。

snowMeezer 根据原画编写了 [角色绘制](mac/Sources/KittenArt.swift)、[服饰](mac/Sources/Costumes.swift)、[雪人](mac/Sources/Scarf.swift)、[动作](mac/Sources/Kittens.swift)和[梯子](mac/Sources/LadderArt.swift)代码。应用图标和演示图也使用了这些角色。仓库未收录原图。代码许可不涵盖原画和角色形象。如需另行使用，请以原画作者的说明为准。

## 代码来源与许可

Mac 版以 [Snowhush](https://github.com/mbezruchko/Snowhush/tree/c2f3da8bda5ba172bdf708a5c17d8afc6b7a2cce) 为基础，沿用雪花纹理、Metal 渲染、积雪模拟、窗口跟踪与墙纸景深。snowMeezer 调整了中文系统下的 Dock 定位、墙纸路径处理和菜单，并加入猫咪、脚印、爬梯和雪球互动。Windows 版沿用雪面纹理和角色绘制成果，参考 Snowhush 的窗口跟踪方式，用 Win32 和 C++ 实现桌面雪景与任务栏互动。详见 [Windows 版说明](windows/NOTICES.txt)。项目沿用 [PolyForm Noncommercial 1.0.0](LICENSE)，**仅供非商业使用**。

Required Notice: Copyright 2026 Mykhailo Bezruchko (https://github.com/mbezruchko/Snowhush)

[SnowTale](https://github.com/zeyu-snowtale/SnowTale/tree/55524ebb2b6dee7c82551109753477957b56e139) 提供了搭梯上下 Dock 的灵感和 Dock 宽度估算的基础代码，保留其 [MIT 许可](mac/Resources/LICENSE-SnowTale.txt)。墙纸深度使用 Lihe Yang 等人的 Depth Anything V2 Small 模型，保留 [Apache 2.0 许可](mac/Resources/DepthAnything-LICENSE.txt)。详见[随包说明](mac/Resources/NOTICES.txt)。
