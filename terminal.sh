#!/bin/sh
# Super+Enter. Float mode launches a normal kitty (the 62%×70% rule).
# Split mode launches a separate class that stays a half-screen float,
# so dwindle does not stretch the terminal across the monitor.
mode_file="${XDG_STATE_HOME:-$HOME/.local/state}/qiehuan/mode"
mode=float
if [ -f "$mode_file" ]; then
	mode=$(tr -d '[:space:]' < "$mode_file")
fi
if [ "$mode" = "tile" ]; then
	exec kitty --class qiehuan-term "$@"
fi
exec kitty "$@"
