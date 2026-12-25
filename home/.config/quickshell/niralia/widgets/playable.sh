#!/bin/sh
# Print a version of a picture that Qt can animate. Qt shows only the first frame of an animated PNG,
# so those are converted once to lossless WebP, which keeps transparency. Other files are used as they are.
file=$1
if [ -r "$file" ] && [ "$(head -c 4 "$file" | tail -c 3)" = PNG ] && head -c 1048576 "$file" | grep -qa acTL && command -v ffmpeg >/dev/null; then
    cache="${XDG_CACHE_HOME:-$HOME/.cache}/niralia-widgets"
    copy="$cache/$(stat -Lc '%n %Y %s' "$file" | sha256sum | cut -c1-24).webp"
    mkdir -p "$cache"
    if [ ! -s "$copy" ]; then
        part=$(mktemp "$cache/convert.XXXXXX")
        if ffmpeg -nostdin -loglevel error -y -i "$file" -fps_mode passthrough -c:v libwebp_anim -lossless 1 -loop 0 -f webp "$part" >&2; then
            mv "$part" "$copy"
        else
            rm -f "$part"
        fi
    fi
    [ -s "$copy" ] && file=$copy
fi
printf '%s\n' "$file"
