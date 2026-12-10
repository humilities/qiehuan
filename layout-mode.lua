-- qiehuan: toggle Hyprland between all-floating and dwindle splits.
-- Loaded from ~/.config/hypr/hyprland.lua. See README.md.

local STATE_NAME = "mode"
local RULE_NAME = "qiehuan-all-float"
local TERM_RULE = "qiehuan-tile-term"
local TERM_CLASS = "qiehuan-term"
local FLOAT_W = 0.62
local FLOAT_H = 0.70
-- Split mode: Super+Enter must not cover the monitor. Float mode keeps 62%×70%.
local TILE_TERM_W = 0.50
local TILE_TERM_H = 0.56

-- These already have their own float rules. The mode switch leaves them alone.
local STAY_CLASS = {
	["org.gnome.Calculator"] = true,
	["gnome-calculator"] = true,
	["galculator"] = true,
	["blueman-manager"] = true,
	["org.gnome.Nautilus"] = true,
	["xdg-desktop-portal"] = true,
	["zoom"] = true,
	["dev.duxlabs.shell"] = true,
	["com.danklinux.dms"] = true,
	["glass-term"] = true,
}

local function state_path()
	local home = os.getenv("HOME") or ""
	local root = os.getenv("XDG_STATE_HOME")
	if not root or root == "" then
		root = home .. "/.local/state"
	end
	return root .. "/qiehuan/" .. STATE_NAME
end

local function read_mode()
	local f = io.open(state_path(), "r")
	if not f then
		return "float"
	end
	local text = f:read("*a") or ""
	f:close()
	if text:find("tile", 1, true) then
		return "tile"
	end
	return "float"
end

local function write_mode(mode)
	local path = state_path()
	local dir = path:match("^(.*)/")
	os.execute("mkdir -p '" .. dir .. "'")
	local f = io.open(path, "w")
	if not f then
		return
	end
	f:write(mode, "\n")
	f:close()
end

local function stay_floating(win)
	if win.pinned then
		return true
	end
	local class = win.class or ""
	local title = win.title or ""
	if STAY_CLASS[class] then
		return true
	end
	if title == "Picture-in-Picture" or title == "notificationtoasts" then
		return true
	end
	return false
end

local function monitor_of(win)
	if win and win.monitor and win.monitor.width then
		return win.monitor
	end
	local mon = hl.get_active_monitor()
	if type(mon) == "table" and mon[1] and not mon.width then
		return mon[1]
	end
	return mon
end

-- Window rules use logical pixels (physical / scale). 2560x1600 at 1.33
-- is 1920x1200, and 0.62 x 0.70 of that is 1190x840.
local function span_pixels(mon, frac_w, frac_h)
	local scale = (mon and mon.scale) or 1
	if scale <= 0 then
		scale = 1
	end
	local width = (mon and mon.width) or 1920
	local height = (mon and mon.height) or 1200
	return math.floor(width / scale * frac_w + 0.5), math.floor(height / scale * frac_h + 0.5)
end

local function try_dispatch(dsp)
	pcall(hl.dispatch, dsp)
end

local rule
local term_rule

local function rule_spec(enabled)
	return {
		name = RULE_NAME,
		enabled = enabled,
		match = { class = ".*" },
		float = true,
		size = { "(monitor_w*0.62)", "(monitor_h*0.70)" },
		center = true,
	}
end

local function set_rule(enabled)
	if rule and rule.set_enabled then
		rule:set_enabled(enabled)
		return
	end
	rule = hl.window_rule(rule_spec(enabled))
end

-- Only the Super+Enter launcher uses this class, and only in tile mode.
-- A tiled kitty with nothing beside it fills the monitor; this keeps it floating.
local function term_rule_spec(enabled)
	return {
		name = TERM_RULE,
		enabled = enabled,
		match = { class = "^" .. TERM_CLASS .. "$" },
		float = true,
		size = { "(monitor_w*0.50)", "(monitor_h*0.56)" },
		center = true,
	}
end

local function set_term_rule(enabled)
	if term_rule and term_rule.set_enabled then
		term_rule:set_enabled(enabled)
		return
	end
	term_rule = hl.window_rule(term_rule_spec(enabled))
end

local function place_float(win, frac_w, frac_h)
	if not win.floating then
		try_dispatch(hl.dsp.window.float({ window = win, action = "on" }))
	end
	local w, h = span_pixels(monitor_of(win), frac_w, frac_h)
	try_dispatch(hl.dsp.window.resize({ window = win, x = w, y = h }))
	try_dispatch(hl.dsp.window.center({ window = win }))
end

local function each_normal_window(fn)
	local windows = hl.get_windows() or {}
	for _, win in ipairs(windows) do
		if win and not stay_floating(win) then
			fn(win)
		end
	end
end

local function unset_fullscreen(win)
	if (win.fullscreen or 0) == 0 and (win.fullscreen_client or 0) == 0 then
		return
	end
	try_dispatch(hl.dsp.window.fullscreen({ window = win, action = "unset" }))
end

local function apply_to_existing(mode)
	each_normal_window(function(win)
		unset_fullscreen(win)
		if win.class == TERM_CLASS then
			if mode == "tile" then
				place_float(win, TILE_TERM_W, TILE_TERM_H)
			else
				place_float(win, FLOAT_W, FLOAT_H)
			end
			return
		end
		if mode == "tile" then
			if win.floating then
				try_dispatch(hl.dsp.window.float({ window = win, action = "off" }))
			end
			return
		end
		place_float(win, FLOAT_W, FLOAT_H)
	end)
end

local function notify(mode)
	local label = mode == "float" and "全浮动" or "分切"
	try_dispatch(hl.dsp.exec_cmd(
		"notify-send -a qiehuan -t 1800 '窗口模式' '" .. label .. "'"
	))
end

local function apply(mode, opts)
	opts = opts or {}
	set_rule(mode == "float")
	set_term_rule(mode == "tile")
	if opts.sync_windows then
		apply_to_existing(mode)
	end
	write_mode(mode)
	if opts.notify then
		notify(mode)
	end
end

local function toggle()
	local next_mode = read_mode() == "float" and "tile" or "float"
	apply(next_mode, { sync_windows = true, notify = true })
end

rule = hl.window_rule(rule_spec(read_mode() == "float"))
term_rule = hl.window_rule(term_rule_spec(read_mode() == "tile"))

-- A reload should keep the saved mode for new windows. Only the tile
-- side restacks existing windows; float mode must not recenter them.
if read_mode() == "tile" then
	apply("tile", { sync_windows = true })
end

hl.bind("SUPER + SHIFT + space", toggle, { description = "切换全浮动 / 分切" })
