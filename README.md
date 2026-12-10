# qiehuan

在 Hyprland 里用一个按键，在**全浮动**和**分切**之间切换。

当前这台机器是 Hyprland 0.56.2，配置是 Lua（`~/.config/hypr/hyprland.lua`）。布局本来就是 dwindle，全浮动来自一条匹配所有窗口的规则：

```lua
hl.window_rule({
  match = { class = ".*" },
  float = true,
  size = { "(monitor_w*0.62)", "(monitor_h*0.70)" },
  center = true,
})
```

所以切换不用换布局。全浮动时打开这条规则；分切时关掉它，窗口回到 dwindle 的切分。

## 按键

`Super + Shift + Space`

- **全浮动**：普通窗口浮动，新窗口约为屏幕的 62% × 70%，并居中。已经打开的普通窗口也会收成这个尺寸。
- **分切**：普通窗口取消浮动，由 dwindle 重新切开。新窗口直接平铺。

右上角会有一条通知（`notify-send`），写着「全浮动」或「分切」。

单个窗口的浮动开关还是原来的 `Super + Alt + Space`，和这个模式开关互不占用。

### 终端

`Super + Enter` 走 `terminal.sh`。

- **全浮动**：普通 kitty，仍是大约 62% × 70%。
- **分切**：用单独的 class `qiehuan-term` 打开，浮动在屏幕约 50% × 56% 并居中，不铺满显示器。分切里如果它是唯一的平铺窗口，dwindle 会把它拉成全屏，所以这里故意不让它参与平铺。

`Super + Shift + Enter` 的玻璃终端不变。

## 接入

`layout-mode.lua` 在配置里原来那条全浮动规则的位置加载：

```lua
dofile(os.getenv("HOME") .. "/Documents/qiehuan/layout-mode.lua")
```

仓库放在 `~/Documents/qiehuan`。换位置的话，改这一行路径。

## 会保持浮动的窗口

这些窗口本来就有自己的浮动规则，两种模式都不去动它们：

- 计算器、Nautilus、Blueman、门户对话框、Zoom
- Firefox 的画中画、Steam 的通知
- DMS 面板、liquid-glass 终端（`glass-term`）
- 钉住的窗口

## 状态

当前模式写在 `~/.local/state/qiehuan/mode`（或 `$XDG_STATE_HOME/qiehuan/mode`），内容是 `float` 或 `tile`。

没有这个文件时按全浮动处理，和改之前一样。Hyprland 重新加载后，新窗口跟这个文件走。重新加载时，如果文件里是 `tile`，已经打开的普通窗口会再铺一次；如果是 `float`，不会把你摆好的浮动窗口重新居中。

## 文件

| 文件 | 作用 |
| --- | --- |
| `layout-mode.lua` | 规则、按键、已打开窗口的切换 |
| `terminal.sh` | `Super + Enter`：按当前模式决定终端尺寸 |
| `docs/process.md` | 为什么这样做，以及边界 |

设计过程见 [docs/process.md](docs/process.md)。
