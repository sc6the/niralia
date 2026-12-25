#!/bin/bash
# Install or update Niralia, a desktop shell for niri.
#
#   ./install.sh               Show what will happen, ask, then install
#     --yes                    Do not ask
#     --dry-run                Only show what would change
#     --optional               Also install the optional programs (nirimod, Thunar, btop, …)
#     --login                  Also set up the Niralia login screen (uses sudo)
#     --typing                 Also set up the key press counter for the mascot (uses sudo)
#     --no-packages            Do not install any programs
set -euo pipefail

yes=false dry=false optional=false login=false typing=false packages=true
for option in "$@"; do
    case $option in
        --yes) yes=true ;;
        --dry-run) dry=true ;;
        --optional) optional=true ;;
        --login) login=true ;;
        --typing) typing=true ;;
        --no-packages) packages=false ;;
        -h|--help) sed -n '2,11s/^# \{0,1\}//p' "$0"; exit ;;
        *) sed -n '2,11s/^# \{0,1\}//p' "$0" >&2; exit 2 ;;
    esac
done

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source=$here/home
home=${HOME:?HOME is not set}
state=$home/.local/state/niralia
manifest=$state/installed
backup=$state/backups/$(date +%Y-%m-%d_%H-%M-%S)
doctor=$source/.local/bin/niralia-doctor

[ "$(id -u)" != 0 ] || { echo "Run this as your own user, not as root. It asks for sudo when needed." >&2; exit 1; }
command -v pacman > /dev/null || { echo "Niralia needs Arch Linux or a system based on it." >&2; exit 1; }
for folder in "${XDG_CONFIG_HOME:-$home/.config}" "${XDG_DATA_HOME:-$home/.local/share}"; do
    case $folder in
        "$home/.config"|"$home/.local/share") ;;
        *) echo "Niralia installs into ~/.config and ~/.local/share, but this account uses $folder." >&2; exit 1 ;;
    esac
done
ask() {  # ask QUESTION: true unless the answer is no
    if $yes || $dry; then return 0; fi
    local answer
    read -rp "$1 [Y/n] " answer
    case $answer in ''|[YyJj]*) return 0 ;; *) return 1 ;; esac
}

echo "Niralia $(cat "$source/.config/quickshell/niralia/VERSION")"
echo
echo "This will:"
if $packages; then
    # The list goes through the same check as "niralia doctor".
    "$doctor" --install --dry-run $($optional && echo --optional) | sed '/^Would run/d; s/^/  /'
fi
echo "  Copy the shell to ~/.config and ~/.local, including a niri configuration."
[ -L "$home/.config/niralia/current" ] || echo "  Download the default wallpaper from motionbgs.com (23 MB)."
echo "  Files that are replaced are kept in ~/.local/state/niralia/backups."
! $typing || echo "  Set up the key press counter as a system service."
! $login || echo "  Replace the login screen with greetd. The current one stays installed as a fallback."
echo
ask "Continue?" || { echo "Nothing was changed."; exit 1; }

if $packages && ! $dry; then
    # The list was shown and agreed to above.
    "$doctor" --install --yes $($optional && echo --optional)
fi

# The manifest has one line for each file: checksum, what was there before, path.
# Before is a backup file, "-" for nothing or "=" for the same file.
declare -A known original
if [ -f "$manifest" ]; then
    while IFS=$'\t' read -r sum before path; do known[$path]=$sum original[$path]=$before; done < "$manifest"
fi
checksum() {
    if [ -L "$1" ]; then readlink -- "$1" | sha256sum | cut -c1-64; else sha256sum < "$1" | cut -c1-64; fi
}
# People edit these. After the first installation they are only updated while nobody changed them.
personal() {
    case $1 in
        .config/niri/*|.config/foot/*|.config/rofi/*|.config/gtk-*|.config/fastfetch/*|.config/niralia/fonts.json) return 0 ;;
        *) return 1 ;;
    esac
}

temporary=
trap '[ -z "$temporary" ] || rm -f -- "$temporary"' EXIT
installed=0 kept=()
$dry || { mkdir -p "$state"; : > "$manifest.new"; }
record() { $dry || printf '%s\t%s\t%s\n' "$1" "$2" "$3" >> "$manifest.new"; }

while IFS= read -r -d '' file; do
    path=${file#"$source/"}
    target=$home/$path
    sum=$(checksum "$file")
    before=${original[$path]:-}
    if [ -d "$target" ] && [ ! -L "$target" ]; then
        echo "There is a folder where a file belongs: $target" >&2
        exit 1
    fi
    if [ -e "$target" ] || [ -L "$target" ]; then
        now=$(checksum "$target" 2> /dev/null || echo unreadable)
        if [ "$now" = "$sum" ]; then
            record "$sum" "${before:-=}" "$path"
            continue
        fi
        if [ -n "${known[$path]:-}" ] && [ "$now" != "${known[$path]}" ] && personal "$path"; then
            kept+=("$path")
            record "${known[$path]}" "$before" "$path"
            continue
        fi
        # An unchanged file of an earlier version needs no backup.
        if [ "$now" != "${known[$path]:-}" ]; then
            if $dry; then
                echo "Would back up ~/$path"
            else
                mkdir -p "$(dirname "$backup/$path")"
                cp -aT -- "$target" "$backup/$path"
            fi
            before=${before:-$backup/$path}
        fi
    fi
    installed=$((installed + 1))
    if $dry; then echo "Would install ~/$path"; continue; fi
    mkdir -p "$(dirname "$target")"
    temporary=$(mktemp -- "$(dirname "$target")/.niralia.XXXXXXXX")
    cp -dT --preserve=mode,links -- "$file" "$temporary"
    mv -fT -- "$temporary" "$target"
    temporary=
    record "$sum" "${before:--}" "$path"
done < <(find "$source" \( -type f -o -type l \) -print0 | sort -z)

if ! $dry; then
    # Files that an earlier version had and this one has not.
    for path in "${!known[@]}"; do
        [ ! -e "$source/$path" ] && [ ! -L "$source/$path" ] || continue
        target=$home/$path
        if [ -f "$target" ] && [ "$(checksum "$target")" = "${known[$path]}" ]; then rm -- "$target"; fi
    done
    mv -f "$manifest.new" "$manifest"
fi
if $dry; then echo "Would install $installed files."; else echo "Installed $installed files."; fi
[ ! -d "$backup" ] || echo "Replaced files: $backup"
if [ ${#kept[@]} != 0 ]; then
    echo "Kept, because you changed them:"
    printf '  ~/%s\n' "${kept[@]}"
fi
if $dry; then echo "This was a dry run. Nothing was changed."; exit; fi

export PATH="$home/.local/bin:$PATH"
if command -v fc-cache > /dev/null; then fc-cache "$home/.local/share/fonts" || true; fi
# GTK reads these from the desktop settings under Wayland. The old values are kept for uninstall.sh.
if command -v gsettings > /dev/null; then
    while read -r key value; do
        old=$(gsettings get org.gnome.desktop.interface "$key" 2> /dev/null) || continue
        grep -q "^$key " "$state/gsettings" 2> /dev/null || printf '%s %s\n' "$key" "$old" >> "$state/gsettings"
        # The pointer comes from the settings of the shell, so it is only noted here.
        [ -n "$value" ] || continue
        gsettings set org.gnome.desktop.interface "$key" "$value" 2> /dev/null || true
    done <<'KEYS'
color-scheme prefer-dark
gtk-theme adw-gtk3-dark
icon-theme Niralia
cursor-theme
cursor-size
KEYS
fi

# Unpack the pointer theme that is chosen in the settings.
pointer=$(python3 -I - "$home/.config/quickshell/niralia/defaults.json" "$home/.config/niralia/settings.json" <<'PY'
import json, sys
name = ""
for path in sys.argv[1:]:
    try:
        name = json.load(open(path))["cursor"]["theme"]
    except (KeyError, OSError, TypeError, ValueError):
        pass
print(name)
PY
)
niralia-cursor install "$pointer" || true
# White icons for the app launcher.
if [ ! -d "$home/.local/share/icons/RofiWhite" ]; then
    bsdtar -xf "$home/.local/share/niralia/icons/RofiWhite.tar.xz" -C "$home/.local/share/icons"
fi
# The default wallpaper is not part of Niralia, so it comes from its own page:
# https://motionbgs.com/gi-columbina
wallpaper="$home/.config/niralia/wallpapers/Columbina Wings of Judgment.mp4"
if [ ! -L "$home/.config/niralia/current" ] && [ ! -e "$wallpaper" ]; then
    echo "Downloading the wallpaper…"
    if curl -fsSL --connect-timeout 10 --max-time 300 -o "$wallpaper.part" https://motionbgs.com/dl/4k/9166 &&
       echo "868f5fad5a9bc7fc82d416cfc07d090260827244f4629ff6fa21de234b33eea8  $wallpaper.part" | sha256sum --check --status; then
        mv -f -- "$wallpaper.part" "$wallpaper"
    else
        rm -f -- "$wallpaper.part"
        echo "The animated wallpaper could not be downloaded, so a still one is used."
    fi
fi
if [ -L "$home/.config/niralia/current" ]; then
    niralia-theme refresh || niralia-theme init
elif [ -f "$wallpaper" ]; then
    niralia-theme apply "$wallpaper" || niralia-theme init
else
    niralia-theme init
fi

if ! niri validate -c "$home/.config/niri/config.kdl" > "$state/niri-check" 2>&1; then
    cat "$state/niri-check" >&2
    echo "niri does not accept the configuration. Your previous files are in $state/backups." >&2
    exit 1
fi

system=()
! $typing || system+=(--typing)
! $login || system+=(--login)
if [ ${#system[@]} != 0 ]; then
    sudo "$home/.local/share/niralia/system/install.sh" "${system[@]}"
fi

if [ -n "${NIRI_SOCKET:-}" ]; then
    niri msg action load-config-file > /dev/null 2>&1 || true
    niralia restart > /dev/null 2>&1 || true
fi
echo
niralia-doctor | grep -v -e '^ok' -e '^not used' || true
echo
echo "Done. Choose niri on the login screen, or log out and in again if you already use it."
echo "Settings open with Super + Comma, all shortcuts with Super + K."
[ ! -e "$backup/.config/niri" ] || echo "Monitor and keyboard settings from your previous niri files are in $backup/.config/niri. Copy what you need to ~/.config/niri/cfg."
