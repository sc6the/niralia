#!/bin/bash
# Remove Niralia and put back the files that were there before.
#
#   ./uninstall.sh          Show what will happen, ask, then remove
#     --yes                 Do not ask
#
# Installed programs stay. Your settings, widgets and wallpapers stay in ~/.config/niralia.
set -euo pipefail
yes=false
for option in "$@"; do
    case $option in
        --yes) yes=true ;;
        *) sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 2 ;;
    esac
done
[ "$(id -u)" != 0 ] || { echo "Run this as your own user, not as root." >&2; exit 1; }
home=${HOME:?HOME is not set}
state=$home/.local/state/niralia
manifest=$state/installed
[ -f "$manifest" ] || { echo "Niralia was not installed with install.sh for this account." >&2; exit 1; }
changed=$state/backups/removed-$(date +%Y-%m-%d_%H-%M-%S)

echo "This removes Niralia for $(id -un) and restores the files it replaced."
echo "Files you changed since then are kept in $changed."
if ! $yes; then
    read -rp "Continue? [y/N] " answer
    case $answer in [YyJj]*) ;; *) echo "Nothing was changed."; exit 1 ;; esac
fi

# First the system side, while its script is still there.
if [ -e /etc/greetd/niralia.toml ] || [ -e /etc/systemd/system/niralia-typing.service ]; then
    sudo "$home/.local/share/niralia/system/install.sh" --remove
fi
for pid in $(quickshell list -c niralia -j 2> /dev/null | sed -n 's/.*"pid": *\([0-9]*\).*/\1/p'); do kill "$pid" || true; done

checksum() {
    if [ -L "$1" ]; then readlink -- "$1" | sha256sum | cut -c1-64; else sha256sum < "$1" | cut -c1-64; fi
}
while IFS=$'\t' read -r sum before path; do
    target=$home/$path
    [ "$before" != "=" ] || continue
    if [ -e "$target" ] || [ -L "$target" ]; then
        if [ "$(checksum "$target" 2> /dev/null || echo unreadable)" != "$sum" ]; then
            mkdir -p "$(dirname "$changed/$path")"
            cp -aT -- "$target" "$changed/$path"
        fi
        rm -f -- "$target"
    fi
    if [ "$before" != "-" ] && { [ -e "$before" ] || [ -L "$before" ]; }; then
        mkdir -p "$(dirname "$target")"
        cp -aT -- "$before" "$target"
    else
        # Only folders that are empty now.
        (cd "$home" && rmdir -p --ignore-fail-on-non-empty -- "$(dirname "$path")" 2> /dev/null) || true
    fi
done < "$manifest"

if [ -f "$state/gsettings" ] && command -v gsettings > /dev/null; then
    while read -r key value; do gsettings set org.gnome.desktop.interface "$key" "$value" || true; done < "$state/gsettings"
    rm -f "$state/gsettings"
fi
mv -f "$manifest" "$manifest.removed"
[ -z "${NIRI_SOCKET:-}" ] || niri msg action load-config-file > /dev/null 2>&1 || true
echo "Removed. Settings and wallpapers are still in ~/.config/niralia, backups in $state/backups."
