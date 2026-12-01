#!/bin/bash
# Toggle a monitor on/off: monitors.sh UW | 4k
case "$1" in
    UW) OUTPUT=DP-3; RULE="3440x1440@200,6144x0,1" ;;
    4k) OUTPUT=DP-2; RULE="3840x2160@60,2304x0,1" ;;
    *)  notify-send "monitors.sh: gebruik UW of 4k"; exit 1 ;;
esac

# Disabled monitors are missing from `hyprctl monitors`, so check the full list.
IS_DISABLED=$(hyprctl monitors all -j | jq -r ".[] | select(.name==\"$OUTPUT\") | .disabled")

if [ "$IS_DISABLED" = "false" ]; then
    hyprctl keyword monitor "$OUTPUT",disable
    notify-send "$1 uit"
else
    hyprctl keyword monitor "$OUTPUT,$RULE"
    notify-send "$1 aan"
fi
