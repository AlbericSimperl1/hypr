#!/bin/sh
# Toggle screenrecording: running -> stop, otherwise select a region (slurp) and record with wf-recorder.
if pgrep -x wf-recorder >/dev/null; then
    pkill -INT -x wf-recorder
    notify-send "Screenrecording" "Opname gestopt"
    exit 0
fi
dir="$HOME/Videos/recordings"; mkdir -p "$dir"
geom=$(slurp) || exit 0
exec wf-recorder -g "$geom" -f "$dir/rec-$(date +%F_%H-%M-%S).mp4"
