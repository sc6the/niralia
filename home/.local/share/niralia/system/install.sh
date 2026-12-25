#!/bin/bash
# The parts of Niralia that need administrator rights. Replaced files are kept in /var/backups.
#
#   --login    The login screen, through greetd. The current one stays installed as a fallback.
#   --typing   The key press counter that lets the mascot type along. It counts and records nothing else.
#   --remove   Take both away again and return to the previous login screen.
set -euo pipefail
here=$(cd -- "$(dirname -- "$(readlink -f -- "$0")")" && pwd)
login=false typing=false remove=false
for option in "$@"; do
    case $option in
        --login) login=true ;;
        --typing) typing=true ;;
        --remove) remove=true ;;
        *) sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 2 ;;
    esac
done
$login || $typing || $remove || { sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 2; }
[ "$(id -u)" = 0 ] || { echo "Run this with sudo." >&2; exit 1; }
person=${SUDO_USER:-${NIRALIA_USER:-}}
[ -n "$person" ] && [ "$person" != root ] || { echo "Run this with sudo from your own account." >&2; exit 1; }
home=$(getent passwd "$person" | cut -d: -f6)
shell=$home/.config/quickshell/niralia
backup=/var/backups/niralia-$(date +%Y%m%d-%H%M%S)
as_person() { runuser -u "$person" -- env HOME="$home" "$@"; }

keep() {
    [ -e "$1" ] || return 0
    mkdir -p "$backup$(dirname "$1")"
    cp -a "$1" "$backup$1"
}
put() {  # MODE SOURCE TARGET
    if [ -f "$3" ] && cmp -s "$2" "$3"; then return; fi
    keep "$3"
    install -Dm"$1" "$2" "$3"
}

if $remove; then
    previous=$(cat /etc/niralia/previous-login 2>/dev/null || true)
    [ -z "$previous" ] || systemctl enable --force "$previous.service"
    [ -n "$previous" ] || systemctl disable greetd.service 2>/dev/null || true
    systemctl disable niralia-login-fallback.path niralia-typing.service 2>/dev/null || true
    for path in /etc/greetd/niralia.toml /etc/systemd/system/greetd.service.d/niralia.conf \
                /etc/systemd/system/niralia-login-fallback.path /etc/systemd/system/niralia-login-fallback.service \
                /etc/systemd/system/niralia-typing.service /etc/tmpfiles.d/niralia.conf /etc/niralia \
                /usr/local/bin/niralia-login /usr/local/lib/niralia /usr/local/lib/niralia-typing /usr/local/share/niralia; do
        [ -e "$path" ] || continue
        keep "$path"
        rm -r "$path"
    done
    systemctl daemon-reload
    echo "Removed. The files are in $backup. The login screen changes with the next start."
    exit 0
fi

if $typing; then
    echo "Installing the key press counter…"
    put 755 "$home/.config/niralia/typing/niralia-typing" /usr/local/lib/niralia-typing
    put 644 "$home/.config/niralia/typing/niralia-typing.service" /etc/systemd/system/niralia-typing.service
    # The same service under the name it had before the shell was called Niralia.
    if [ -f /etc/systemd/system/material-typing.service ]; then
        systemctl disable --now material-typing.service || true
        keep /etc/systemd/system/material-typing.service
        keep /usr/local/lib/material-typing
        rm -f /etc/systemd/system/material-typing.service /usr/local/lib/material-typing
    fi
    systemctl daemon-reload
    systemctl enable niralia-typing.service
    systemctl restart niralia-typing.service
    systemctl is-active --quiet niralia-typing.service || echo "The key press counter did not start. The mascot works without it." >&2
fi

if $login; then
    echo "Installing the login screen…"
    [ -f "$shell/greeter/shell.qml" ] || { echo "Install Niralia for $person first." >&2; exit 1; }
    missing=()
    for package in greetd quickshell niri python; do pacman -Q "$package" > /dev/null 2>&1 || missing+=("$package"); done
    [ ${#missing[@]} = 0 ] || pacman -S --needed --noconfirm "${missing[@]}"
    systemd-sysusers

    mkdir -p /etc/niralia
    active=$(basename "$(readlink /etc/systemd/system/display-manager.service 2>/dev/null || echo none)" .service)
    case $active in
        none|greetd) ;;
        *) echo "$active" > /etc/niralia/previous-login ;;
    esac

    put 755 "$here/greeter-session" /usr/local/lib/niralia/greeter-session
    put 755 "$here/niralia-login" /usr/local/bin/niralia-login
    put 644 "$here/greeter.kdl" /usr/local/share/niralia/greeter.kdl
    put 644 "$shell/mascots.json" /usr/local/share/niralia/mascots.json
    put 644 "$shell/greeter/shell.qml" /usr/local/share/niralia/greeter/shell.qml
    put 644 "$shell/greeter/machine.py" /usr/local/share/niralia/greeter/machine.py
    put 644 "$here/greetd.toml" /etc/greetd/niralia.toml
    put 644 "$here/greetd-dropin.conf" /etc/systemd/system/greetd.service.d/niralia.conf
    put 644 "$here/niralia-login-fallback.path" /etc/systemd/system/niralia-login-fallback.path
    put 644 "$here/niralia-login-fallback.service" /etc/systemd/system/niralia-login-fallback.service
    put 644 "$here/tmpfiles.conf" /etc/tmpfiles.d/niralia.conf
    systemd-tmpfiles --create /etc/tmpfiles.d/niralia.conf

    # Unlock the keyrings with the login password, as other login screens do.
    if ! grep -q pam_gnome_keyring /etc/pam.d/greetd; then
        keep /etc/pam.d/greetd
        cat >> /etc/pam.d/greetd <<'PAM'
-auth      optional     pam_gnome_keyring.so
-auth      optional     pam_kwallet5.so
-session   optional     pam_gnome_keyring.so auto_start
-session   optional     pam_kwallet5.so auto_start
PAM
    fi

    # The login screen cannot read fonts in a home folder.
    while read -r family; do
        as_person fc-list "$family" file | sed 's/: *$//' | while read -r font; do
            [[ $font != "$home"/* ]] || put 644 "$font" "/usr/local/share/fonts/niralia/$(basename "$font")"
        done
    done < <(python3 -I -c 'import json,sys; print(*{pack["ui"] for pack in json.load(open(sys.argv[1]))}, sep="\n")' "$home/.config/niralia/fonts.json")
    [ ! -d /usr/local/share/fonts/niralia ] || fc-cache /usr/local/share/fonts/niralia

    # You write this folder, the login screen only reads it.
    install -d -o "$person" -g greeter -m 2750 /var/lib/niralia-greeter
    as_person "$home/.local/bin/niralia-theme" sync-login
    niri validate -c /usr/local/share/niralia/greeter.kdl
    systemctl daemon-reload
    /usr/local/bin/niralia-login greetd
    echo
    echo "The new login screen appears after a restart. If it cannot start three times, $(cat /etc/niralia/previous-login 2>/dev/null || echo 'a text console') takes over by itself."
    echo "To go back by hand: sudo niralia-login previous. From a text console (Ctrl+Alt+F3) this works too."
fi
[ ! -d "$backup" ] || echo "Replaced files: $backup"
