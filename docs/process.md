# 切换过程

## 要解决的事

桌面平时是全浮动：每个普通窗口都浮着，大约占屏幕 62% × 70%，并居中。需要的另一种状态是分切，也就是 Hyprland 的 dwindle：窗口平铺，焦点和方向键按切分走。

两种状态用一个按键来回切，已经打开的窗口也要跟着变，不能只影响之后新开的窗口。

## 为什么不用换布局

`~/.config/hypr/hyprland.lua` 里 `general.layout` 已经是 `dwindle`，`dwindle.preserve_split` 也开着。窗口看起来全是浮动，是因为配置前面有一条：

```lua
hl.window_rule({ match = { class = ".*" }, float = true, size = { "(monitor_w*0.62)", "(monitor_h*0.70)" }, center = true })
```

`class = ".*"` 盖住所有普通窗口。分切不需要第二套布局，只要这条规则能在运行时关掉。

Hyprland 0.56 的 Lua 规则可以起名字，句柄上有 `set_enabled`。同名再调用 `hl.window_rule` 会更新同一条规则。这条规则命名为 `qiehuan-all-float`。

## 按键按下时发生什么

1. 读 `~/.local/state/qiehuan/mode`。没有文件，或内容不是 `tile`，就当作 `float`。
2. 目标是另一边：`float` 换成 `tile`，或相反。
3. 打开或关闭 `qiehuan-all-float`。新窗口立刻按新模式出现。
4. 遍历当前已映射的窗口。例外窗口跳过。
5. 普通窗口如果正在全屏，先取消全屏，否则切了模式也看不出切分。
6. 去分切：还浮着的窗口 `float` action `off`（settiled）。
7. 去全浮动：还铺着的窗口 `float` action `on`，再按逻辑像素缩到 62% × 70% 并居中。
8. 把新模式写回状态文件，并发一条通知。

逻辑像素是物理分辨率除以缩放。这台屏幕是 2560×1600、缩放 1.33，逻辑尺寸约 1920×1200，62% × 70% 就是 1190×840，和原来那条规则算出来的窗口一致。`resize` 不写 `relative` 时是绝对尺寸。

## 分切时的终端

`Super + Enter` 在分切模式下如果直接打开 kitty，而工作区里没有别的平铺窗口，dwindle 会把这一个窗口拉满整块屏幕。浮动模式可以保持 62% × 70%，分切模式不行。

所以 `terminal.sh` 在 `mode` 为 `tile` 时执行 `kitty --class qiehuan-term`。规则 `qiehuan-tile-term` 只在分切时启用：这个 class 浮动，尺寸是屏幕的 50% × 56%，居中。切回全浮动时这条规则关掉，已打开的 `qiehuan-term` 收成普通的 62% × 70%。再切回分切时，它重新变成半屏浮动，不会被铺满。

玻璃终端仍是 `Super + Shift + Enter`，不走这条规则。

## 重新加载配置时

`hyprctl reload` 会重新执行 Lua。

- 状态是 `float`：规则保持打开。已经摆好的浮动窗口不动，避免每次重载都被拉回屏幕中间。
- 状态是 `tile`：规则关掉，并再把普通窗口铺一次。这样重载不会把分切状态退回全浮动。

## 例外

后面还有计算器、文件管理器、画中画、Steam 通知、Zoom、DMS、`glass-term` 自己的浮动规则。模式开关如果把它们也铺进切分，对话框和玻璃终端会变形。所以这些 class / title，以及钉住的窗口，两种模式都保持原样。

## 和单窗口浮动的关系

`Super + Alt + Space` 仍只翻转当前这一个窗口。`Super + Shift + Space` 翻转的是整套模式。在分切模式下，仍可以用原来的按键把某一个窗口临时浮起来；下一个新窗口还是平铺，直到再按一次模式键。

## 接入点

`hyprland.lua` 里删掉原来那条匿名的全浮动规则，改成：

```lua
dofile(os.getenv("HOME") .. "/Documents/qiehuan/layout-mode.lua")
```

必须放在原来的位置，也就是其它更具体的窗口规则之前。这样计算器那几条规则仍然写在后面，可以盖住自己的尺寸。
