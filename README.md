# 雪团子 · snowMeezer

雪落在窗口上沿，也在 Mac 的 Dock 上堆起一排小雪坡。左边的小巫师搭起木梯，抱着扫帚爬上去。过一会儿，小驯鹿从另一头爬下来，梯子也跟着收起来。把鼠标往猫咪身边挪一挪，它会抬头看你。

**[下载 Mac 免安装版](https://github.com/jooollyzhao/snowMeezer/releases/latest/download/snowMeezer-macOS-Universal.zip)**　·　[版本记录](https://github.com/jooollyzhao/snowMeezer/releases)

<p align="center">
  <img src="media/first-snow.gif" width="824" alt="六只手绘暹罗猫在雪地和 Dock 上活动。小巫师从左侧搭梯子爬上去，小驯鹿从右侧爬下来。">
</p>

*演示使用 snowMeezer 1.1.0 的雪景与角色动画。背景、日历、时钟和 Dock 为模拟桌面。实际使用时，你的墙纸和窗口会保留原样。*

## 第一次下雪

需要 **macOS 14 或更高版本**，支持 Apple 芯片和 Intel Mac，需要 Metal。解压 ZIP，把 `snowMeezer.app` 拖进「应用程序」，双击打开。它住在屏幕右上角的雪花菜单里。

点一下 **「快铺一层雪」**，再拖一拖积了雪的窗口。用指针从窗口顶端扫过，雪会跟着散落。想让工作区清爽一点，在「设置」里勾选「在窗口后面」，或者在「积雪位置」里只留下喜欢的地方。

| 想做什么 | 打开雪花菜单 |
| --- | --- |
| 看小猫架木梯 | 暹罗猫和雪人 → 现在搭梯子 |
| 让它们打雪仗 | 暹罗猫和雪人 → 现在扔个雪球 |
| 增减猫咪 | 暹罗猫和雪人 → 猫咪总数 |
| 只留下雪景 | 选「收起猫咪」，再关掉「程序坞上的蓝围巾雪人」 |
| 暂时收起整个画面 | 暂停并隐藏 |

## 雪地里的八套装扮

![三套冬装、蓝围巾雪人和五套万圣节装扮](media/cast.png)

默认六只，最多八只。这个数包含在屏幕底边散步的猫和在 Dock 上玩雪的猫。选「猫咪换装」→「每只穿不同的」，再选八只，就能一次见到所有造型。蓝围巾雪人可以单独开关。

猫咪需要**屏幕底部的横向 Dock**。如果用的是自动隐藏，把指针移到屏幕下沿让 Dock 出现。猫咪和梯子需要两侧留有落脚的地方，空间不足时会减少出场数量或暂停搭梯子。可以先把「猫咪大小」调成「小巧」。

## 使用说明

雪花和猫咪会让鼠标点击穿过。墙纸景深在 Mac 本机计算。积雪位置可分别选择屏幕底边、程序坞、窗口、小组件、墙纸和桌面选择框。默认在全屏应用中隐藏。

1.1.0 采用本地签名，未经 Apple 公证。程序坞和窗口定位使用部分 macOS 私有接口，系统更新后定位效果可能变化。下载后可在[发布页](https://github.com/jooollyzhao/snowMeezer/releases/latest)核对 ZIP 的 SHA-256 校验值。

## 致谢与许可

雪景、积雪、窗口跟踪和墙纸景深基于 [Snowhush](https://github.com/mbezruchko/Snowhush)，遵循 [PolyForm Noncommercial 1.0.0](https://polyformproject.org/licenses/noncommercial/1.0.0/)。**仅供非商业使用。**

Required Notice: Copyright 2026 Mykhailo Bezruchko (https://github.com/mbezruchko/Snowhush)

搭梯子的灵感来自 [SnowTale](https://github.com/zeyu-snowtale/SnowTale)，程序坞宽度估算改编自该项目的 MIT 许可代码。墙纸景深使用 Depth Anything V2 Small 模型。完整许可和修改说明随应用附带。

暹罗猫和蓝围巾雪人的造型参考了小红书作者 **@Jemua就是芥末啦**（小红书号 4970096268）的插画，用程序重新绘制并制作动画。此项目为独立制作。

本仓库提供 macOS 下载、演示和版本记录。
