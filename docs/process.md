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

## 终端

终端跟其它普通窗口走同一条规则，没有单独的尺寸或浮动例外。

`Super + Enter` 启动的是 `kitty`，class 是 `kitty`。玻璃或原生外观由 `glass-mode` 写在 `glass-choice.lua` 里，匹配的就是这个 class。改成别的 class 会绕开玻璃规则，打开的就是原生终端。

分切时这条全浮动规则关掉，之后的摆放完全交给 dwindle：新窗口切开的是当前焦点那一块，比例是对半，不保留上一次的切分。窗口移动和切分走 Hyprland 示例里的贝塞尔曲线（控制点 0.05, 0.9 和 0.1, 1.05），`windows` 用 slide，开合用 popin。全浮动时终端跟别的窗口一样大约 62% × 70%。

kitty 默认 `remember_window_size yes`。它如果记得上一次是最大化，新窗口会自己请求最大化，dwindle 就切不开焦点那一块，终端会盖住整个工作区。`~/.config/kitty/kitty.conf` 里要写 `remember_window_size no`。这不是 Hyprland 规则，所以不在这个仓库的 Lua 里。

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
