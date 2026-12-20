#!/usr/bin/env bash
# Fills the lock screen's music and notification cards until hyprlock (pid $1) exits.
# Started by lock.sh, which makes the empty glass; hyprlock reloads the images when they change.

CACHE="$HOME/.cache/hyprlock"
export LC_ALL=C.UTF-8  # \u escapes need it
store="$HOME/.local/state/quickshell/notifications.json"  # written by the bar (Notifications.qml)
since=$(date +%s%3N)
tmp=$(mktemp -d)
spectrum_pid=
trap 'stop_spectrum; rm -rf "$tmp"' EXIT

cat >"$tmp/cava.conf" <<'EOF'
[general]
framerate = 30
bars = 5
[smoothing]
noise_reduction = 35
[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 100
channels = mono
[eq]
# music is mostly bass: lift the rest, so all five bars move
1 = 1
2 = 3
3 = 10
4 = 16
5 = 12
EOF

# spectrum: cava's five bars as characters of assets/lock-bars.ttf, read by a label in monitors.conf
spectrum() {
    local v i level chars out
    i=0
    while read -r level; do  # volume 0-100 to one of the font's 24 heights, quiet parts lifted a little
        printf -v "chars[i++]" "\\u$level"
    done < <(awk 'BEGIN { for (v = 0; v <= 100; v++) printf "%x\n", 57344 + int(23 * (v / 100) ^ 0.8 + 0.5) }')
    while IFS=';' read -ra v; do
        printf -v out '%s' "${chars[v[0]]}" "${chars[v[1]]}" "${chars[v[2]]}" "${chars[v[3]]}" "${chars[v[4]]}"
        printf %s "$out" 1<>"$CACHE/bars"  # same length every time, so overwrite without truncating: never read empty
    done < <(exec cava -p "$tmp/cava.conf" 2>/dev/null)
}

stop_spectrum() {
    [ -n "$spectrum_pid" ] && kill "$spectrum_pid" 2>/dev/null && wait "$spectrum_pid" 2>/dev/null
    spectrum_pid=
    rm -f "$CACHE/bars"
}

# titles and messages come from outside: neutralise pango markup and ImageMagick's % \ @ escapes
esc='def esc: gsub("[[:cntrl:]]+"; " ") | gsub("(?<c>[&<>%\\\\@])"; "&#\(.c | explode[0]);") | if . == "" then " " else . end;'

# text <width> <px> <weight> <alpha %> <escaped text>: arguments for one line, cut off with an ellipsis
text() {
    args+=(\( -size "$1x" -define pango:ellipsize=end
        "pango:<span font_desc='Inter Display $3 $2px' foreground='white' alpha='$4%'>$5</span>" \))
}

# at <x> <y>: place the last image there
at() { args+=(-geometry "+$1+$2" -composite); }

# picture <path or url>: prints it as type:path if it really is an image, downloading it if needed
picture() {
    local f=${1#file://} type
    if [[ $1 == http?(s)://* ]]; then
        f="$tmp/art-$(md5sum <<<"$1" | cut -d' ' -f1)"
        [ -f "$f" ] || { curl -fsSL --proto '=http,https' --max-time 5 --max-filesize 10M -o "$f.part" -- "$1" && mv "$f.part" "$f"; } || return 1
    else
        f=$(printf '%b' "${f//%/\\x}")
    fi
    [[ $f == /* ]] && type=$(file -Lb --mime-type -- "$f") || return 1
    case $type in
        image/png | image/jpeg | image/webp | image/gif) echo "${type#image/}:$f[0]" ;;
        image/svg+xml) echo "svg:$f" ;;
        *) return 1 ;;
    esac
}

# icon <stored icon> <app name>: the notification's own picture, else the app's icon from the theme
icon() {
    local name=${2,,} f
    name=${name//[^a-z0-9._-]/-}
    picture "$1" && return
    f=$(find -L ~/.local/share/icons/{MacTahoe,hicolor} /usr/share/icons/hicolor /usr/share/pixmaps \
        -path '*symbolic*' -prune -o \( -name "$name.svg" -o -name "$name.png" \) -size +0 -print 2>/dev/null | sort -V | tail -n1)
    [ -n "$f" ] && picture "$f"
}

# save <output>: render args; moved into place so hyprlock never reads half a file
save() { magick "${args[@]}" "PNG32:$tmp/out.png" && mv "$tmp/out.png" "$1"; }

music() {  # <status> <title> <artist> <art url>
    local glass out w h pad art x glyph pic b
    for glass in "$CACHE"/*-music-glass.png; do
        out=${glass%-glass.png}.png
        read -r w h < <(identify -format '%w %h\n' "$glass")
        if [ -z "$1" ]; then
            args=(-size "${w}x$h" xc:none)
            save "$out"
            continue
        fi
        pad=$((h * 18 / 100)) art=$((h - 2 * pad)) x=$((pad + art + pad)) glyph=$((h * 22 / 100))
        args=("$glass" -background none)

        if pic=$(picture "$4"); then
            args+=(\( "$pic" -resize "${art}x$art^" -gravity center -extent "${art}x$art")
        else
            args+=(\( -size "${art}x$art" gradient:'#6b6b75'-'#3a3a42')
        fi
        args+=(\( -size "${art}x$art" xc:black -fill white -draw "roundrectangle 0,0 $((art - 1)),$((art - 1)) $((art / 7)),$((art / 7))" \)
            -alpha off -compose copyopacity -composite -compose over +gravity \))
        at "$pad" "$pad"

        text $((w - x - h * 32 / 100 - 2 * pad)) $((h * 21 / 100)) SemiBold 100 "$2"
        at "$x" $((h * 24 / 100))
        text $((w - x - h * 32 / 100 - 2 * pad)) $((h * 18 / 100)) Medium 75 "$3"
        at "$x" $((h * 52 / 100))

        # pause bars; while playing, the moving spectrum goes here
        if [ "$1" = Paused ]; then
            b=$((glyph / 3))
            args+=(\( -size "${glyph}x$glyph" xc:none -fill white
                -draw "roundrectangle 0,0 $((b - 1)),$((glyph - 1)) $((b / 3)),$((b / 3)) roundrectangle $((2 * b)),0 $((3 * b - 1)),$((glyph - 1)) $((b / 3)),$((b / 3))" \))
            at $((w - pad - glyph)) $(((h - glyph) / 2))
        fi
        save "$out"
    done
}

notifications() {  # <json>: everything newer than the lock, newest first
    local glass0 base w h gap pad size x i y app icon title body time rawapp pic total
    total=$(jq length <<<"$1")
    for glass0 in "$CACHE"/*-notif-glass0.png; do
        base=${glass0%-glass0.png}
        read -r w h < <(identify -format '%w %h\n' "$glass0")
        gap=$((h * 14 / 100)) pad=$((h * 17 / 100)) size=$((h * 50 / 100))
        x=$((pad + size + pad))
        args=(-size "${w}x$((3 * h + 2 * gap + h * 3 / 10))" xc:none -background none)

        if ((total > 3)); then
            args+=("${base}-glass3.png")
            at $((w * 4 / 100)) $((2 * (h + gap) + h * 7 / 10))
            args+=(-define pango:align=center)
            text "$w" $((h * 14 / 100)) SemiBold 85 "+$((total - 3)) meer"
            at 0 $((3 * h + 2 * gap + h * 7 / 100))
            args+=(+define pango:align)
        fi

        i=0
        while IFS=$'\x1f' read -r app icon title body time rawapp; do
            y=$((i * (h + gap)))
            args+=("${base}-glass$i.png")
            at 0 "$y"
            if pic=$(icon "$icon" "$rawapp"); then
                args+=(\( -size "${size}x$size" "$pic" -resize "${size}x$size" -gravity center -extent "${size}x$size" +gravity \))
                at "$pad" $((y + (h - size) / 2))
            else
                args+=(\( -size "${size}x$size" xc:none -fill 'rgba(255,255,255,0.22)' -draw "roundrectangle 0,0 $((size - 1)),$((size - 1)) $((size / 4)),$((size / 4))" \))
                at "$pad" $((y + (h - size) / 2))
            fi
            text $((w - x - pad)) $((h * 14 / 100)) Medium 70 "$app · $time"
            at "$x" $((y + h * 13 / 100))
            text $((w - x - pad)) $((h * 18 / 100)) SemiBold 100 "$title"
            at "$x" $((y + h * 33 / 100))
            text $((w - x - pad)) $((h * 165 / 1000)) Medium 85 "$body"
            at "$x" $((y + h * 60 / 100))
            ((i++))
        done < <(jq -r "$esc"' .[:3][] | [(.appName | esc), .icon, (.summary | esc), (.body | esc),
            (.time / 1000 | strflocaltime("%H:%M")), (.appName | gsub("[[:cntrl:]]+"; " "))] | join("\u001f")' <<<"$1")
        save "$base.png"
    done
}

last_music=- last_notif=[] tick=0
while kill -0 "$1" 2>/dev/null; do
    # the playing one first, like the bar's MediaWidget
    now=$(playerctl -a metadata --format $'{{status}}\x1f{{title}}\x1f{{artist}}\x1f{{mpris:artUrl}}' 2>/dev/null |
        sort -s -t $'\x1f' -k1,1r | grep -m1 -E '^(Playing|Paused)')
    if [ "$now" != "$last_music" ]; then
        last_music=$now
        IFS=$'\x1f' read -r status title artist art <<<"$now"
        mapfile -t line < <(jq -rn --arg t "$title" --arg a "$artist" "$esc"' $t, $a | esc')
        music "$status" "${line[@]}" "$art"
        if [ "$status" != Playing ]; then stop_spectrum
        elif [ -z "$spectrum_pid" ]; then spectrum & spectrum_pid=$!; fi
    fi

    notif=$(jq -c --argjson since "$since" 'map(select(.time > $since))' "$store" 2>/dev/null)
    if [ -n "$notif" ] && [ "$notif" != "$last_notif" ]; then
        last_notif=$notif
        notifications "$notif"
    fi
    sleep 1
    # hyprlock misses a change made between loading an image and starting to watch it, so nudge it after startup
    ((++tick == 1 || tick == 4)) && touch "$CACHE"/*-music.png "$CACHE"/*-notif.png
done
