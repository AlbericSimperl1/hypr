#!/usr/bin/env bash
# Lock with hyprlock: macOS-like glass cards on awww's current wallpaper, themed from noctalia's palette.
# hyprlock can't refract what's behind a widget, so every card is pre-rendered from the blurred wallpaper, per monitor.
# lock-widgets.sh fills in the music and notification cards while locked.
# `lock.sh --prepare` only builds the files, without locking.

CACHE="$HOME/.cache/hyprlock"
mkdir -p "$CACHE"

# hyprlock inherits the lock, so a second call while baking or locked does nothing
exec 9>"$CACHE/lock"
flock -n 9 || exit 0

# glass <background> <w> <h> <x> <y> <radius %> <tint %> <output>: a pane of glass lying on the background at x,y
glass() {
    local bg=$1 w=$2 h=$3 x=$4 y=$5 tint=$7 out=$8
    local r=$((h * $6 / 100))                           # corner radius
    local bezel=$((r * 9 / 10)) bend=$((h * 14 / 100))  # width of the refracting edge, and how far it bends (px)
    local in=$((line / 2))
    local box="roundrectangle $in,$in $((w - 1 - in)),$((h - 1 - in)) $r,$r"

    # 1 crop, 2 displacement map (red = x, green = y, strongest at the edge), 3 tint,
    # 4 rim light: a soft glow plus a thin line, brightest top-left and bottom-right, 5 rounded corners
    magick "$bg" -crop "${w}x$h+$x+$y" +repage \
        \( -size "${w}x$h" "xc:rgb(50%,50%,49%)" -depth 16 -fx "
            qx=i+0.5-$w/2; qy=j+0.5-$h/2;
            ex=max(abs(qx)-($w/2-$r),0); ey=max(abs(qy)-($h/2-$r),0); len=max(hypot(ex,ey),0.001);
            dir=channel(ex/len*sign(qx), ey/len*sign(qy), 0);
            rim=1-min(max($r-len,0)/$bezel,1); 0.5-0.5*dir*rim*rim*rim" \) \
        -compose displace -define compose:args="${bend}x$bend" -composite \
        -fill black -colorize "$tint" \
        \( -size "${w}x$h" xc:black -fill none -stroke white -strokewidth "$line" -draw "$box" \
            \( +clone -blur "0x$((line * 5))" -evaluate multiply 1.2 \) -compose screen -composite \
            \( -size "${w}x$h" xc: -sparse-color barycentric "0,0 gray(75%) $w,0 gray(35%) 0,$h gray(35%)" \
                -fx "0.5+1.3*abs(u-0.35)" \) -compose multiply -composite \) \
        -compose screen -composite \
        \( -size "${w}x$h" xc:black -fill white -stroke none -draw "roundrectangle 0,0 $((w - 1)),$((h - 1)) $r,$r" \) \
        -alpha off -compose copyopacity -composite -depth 8 "$out"
}

# bake: everything in $CACHE/$name* that only depends on the wallpaper and the screen size
bake() {
    local i pids=() p ok=0
    # blurred at a quarter of the size, which is faster and smoother
    magick "$wall[0]" -auto-orient -resize "${W}x$H^" -gravity center -extent "${W}x$H" +repage \
        -resize 25% -blur "0x$(((H + 360) / 720))" -resize "${W}x$H!" -quality 96 -sampling-factor 1x1 "$img" || return 1

    glass "$img" "$w" "$h" $(((W - w) / 2)) $(((H - h) / 2)) 18 22 "$CACHE/$name-clock.png" & pids+=($!)
    glass "$img" "$mw" "$mh" $(((W - mw) / 2)) $((H - margin - mh)) 28 35 "$CACHE/$name-music-glass.png" & pids+=($!)
    for i in 0 1 2; do
        glass "$img" "$nw" "$nh" $((W - margin - nw)) $((margin + i * (nh + gap))) 28 35 "$CACHE/$name-notif-glass$i.png" & pids+=($!)
    done
    # "+N meer": a narrower card tucked under the third one
    glass "$img" $((nw * 92 / 100)) $((nh * 6 / 10)) $((W - margin - nw * 96 / 100)) $((margin + 2 * (nh + gap) + nh * 7 / 10)) \
        45 45 "$CACHE/$name-notif-glass3.png" & pids+=($!)

    for p in "${pids[@]}"; do wait "$p" || ok=1; done
    return $ok
}

# the spectrum's font
font="$HOME/.local/share/fonts/lock-bars.ttf"
[ -e "$font" ] || { mkdir -p "${font%/*}" && ln -sf "$(realpath "$(dirname "$0")/../assets/lock-bars.ttf")" "$font"; }

wall=$(awww query 2>/dev/null | sed -n 's/.*currently displaying: image: //p' | head -n1)
[ -f "$wall" ] || wall=$(find "$HOME/Pictures/wallpapers" -type f \( -name '*.jpg' -o -name '*.png' -o -name '*.webp' \) | head -n1)

# noctalia regenerates the kitty theme on every wallpaper change, so its palette is the system palette
theme="$HOME/.config/kitty/themes/noctalia.conf"
primary=$(awk '/^active_border_color/{sub("#","",$2); print $2}' "$theme" 2>/dev/null)
err=$(awk '/^color1 /{sub("#","",$2); print $2}' "$theme" 2>/dev/null)

# everything scales with the screen, and hyprlock's font_size can't be a percentage: one block per monitor
hyprctl monitors -j | jq -r '.[] | [.name, if .transform % 2 == 1 then .height, .width else .width, .height end] | @tsv' |
    while IFS=$'\t' read -r name W H; do
        h=$((H * 38 / 100))
        ((h * 192 / 100 > W * 80 / 100)) && h=$((W * 80 / 192))  # portrait screens
        w=$((h * 192 / 100))
        line=$(((H + 360) / 720))                      # rim thickness
        mw=$((H * 28 / 100)) mh=$((H * 68 / 1000))     # music card
        bars=$((mh * 24 / 100))                        # spectrum font size (pt); it is 4/3 as many px high and wide
        nw=$((H * 36 / 100)) nh=$((H * 88 / 1000))     # notification card
        gap=$((nh * 14 / 100)) margin=$((H * 4 / 100)) # gap: also in lock-widgets.sh
        stack=$((3 * nh + 2 * gap + nh * 3 / 10))      # height of three cards and the tucked one

        img="$CACHE/$name.jpg"
        key="$wall $(stat -c %Y "$wall" "$0" | xargs) $W $H"
        if [ ! -f "$img" ] || [ "$key" != "$(cat "$img.key" 2>/dev/null)" ]; then
            rm -f "$img.key"
            if bake; then echo "$key" >"$img.key"; fi
            [ -f "$img" ] || img=$wall
        fi
        # start empty, so nothing from the previous lock shows up
        magick -size "${mw}x$mh" xc:none "PNG32:$CACHE/$name-music.png"
        magick -size "${nw}x$stack" xc:none "PNG32:$CACHE/$name-notif.png"

        cat <<EOF

background {
    monitor = $name
    path = $img
}

image {
    monitor = $name
    path = $CACHE/$name-clock.png
    size = $h
    rounding = 0
    border_size = 0
    halign = center
    valign = center
}

image {
    monitor = $name
    path = $CACHE/$name-music.png
    size = $mh
    rounding = 0
    border_size = 0
    reload_time = 1
    position = 0, $margin
    halign = center
    valign = bottom
}

image {
    monitor = $name
    path = $CACHE/$name-notif.png
    size = $((nw < stack ? nw : stack))
    rounding = 0
    border_size = 0
    reload_time = 1
    position = -$margin, -$margin
    halign = right
    valign = top
}

# spectrum: lock-widgets.sh writes it while music plays; without it, sleep so this barely costs anything
label {
    monitor = $name
    zindex = 1
    text = cmd[update:33] cat $CACHE/bars 2>/dev/null || { sleep 0.3; printf '\\302\\240'; }
    color = rgb(255, 255, 255)
    font_size = $bars
    font_family = Lock Bars
    position = $((mw / 2 - mh * 18 / 100 - bars * 2 / 3)), $((margin + (mh - bars * 4 / 3) / 2))
    halign = center
    valign = bottom
}

label {
    monitor = $name
    zindex = 1
    text = cmd[update:60000] ~/.config/hypr/scripts/lock-date.sh
    color = rgb(255, 255, 255)
    font_size = $((h * 64 / 1000))
    font_family = Inter Display SemiBold
    position = 0, $((h * 29 / 100))
    halign = center
    valign = center
}

label {
    monitor = $name
    zindex = 1
    text = \$TIME
    color = rgb(255, 255, 255)
    font_size = $((h * 45 / 100))
    font_family = Inter Display SemiBold
    position = 0, -$((h * 10 / 100))
    halign = center
    valign = center
}

# fade_on_empty: only there once you start typing
input-field {
    monitor = $name
    size = $((h * 70 / 100)), $((h * 11 / 100))
    rounding = -1
    outline_thickness = $line
    outer_color = rgba(255, 255, 255, 0.35)
    inner_color = rgba(20, 20, 24, 0.5)
    font_color = rgb(255, 255, 255)
    font_family = Inter Display
    placeholder_text =
    fail_text = \$FAIL (\$ATTEMPTS)
    check_color = \$primary
    fail_color = \$error
    capslock_color = \$error
    dots_size = 0.24
    dots_spacing = 0.5
    fade_on_empty = true
    position = 0, -$((h * 64 / 100))
    halign = center
    valign = center
}
EOF
    done >"$CACHE/monitors.conf"

cat >"$CACHE/vars.conf" <<EOF
\$primary = rgb(${primary:-98cbff})
\$error = rgb(${err:-ffb4ab})
EOF

rm -f "$CACHE/bars"
[ "$1" = --prepare ] && exit 0

# 9>&-: only hyprlock may hold the lock, or a leftover child would block the next one
"$(dirname "$0")/lock-widgets.sh" $$ 9>&- &
exec hyprlock
