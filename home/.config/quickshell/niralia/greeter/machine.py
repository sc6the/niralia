"""Print the sessions and people that can sign in on this computer as JSON."""
import configparser
import glob
import json
import os
from pathlib import Path
import pwd
import shlex
import shutil
import socket

FOLDERS = ("/usr/local/share/wayland-sessions", "/usr/share/wayland-sessions")


def sessions():
    found = {}
    for folder in FOLDERS:
        for path in sorted(Path(folder).glob("*.desktop")):
            if path.stem in found:
                continue
            entry = configparser.ConfigParser(interpolation=None, strict=False)
            entry.optionxform = str
            try:
                entry.read(path, encoding="utf-8")
                fields = entry["Desktop Entry"]
                command = [word for word in shlex.split(fields["Exec"]) if not (len(word) == 2 and word[0] == "%")]
            except (configparser.Error, KeyError, OSError, ValueError):
                continue
            if "true" in (fields.get("Hidden", "").lower(), fields.get("NoDisplay", "").lower()) or not command:
                continue
            if fields.get("TryExec") and not shutil.which(fields["TryExec"]):
                continue
            found[path.stem] = {"id": path.stem, "name": fields.get("Name", path.stem), "command": command,
                                "desktop": fields.get("DesktopNames", path.stem).strip(";").replace(";", ":")}
    return sorted(found.values(), key=lambda session: session["name"].lower())


def users():
    return [{"name": entry.pw_name} for entry in pwd.getpwall()
            if 1000 <= entry.pw_uid < 60000 and os.path.basename(entry.pw_shell) not in ("nologin", "false")]


def facts():
    release = {}
    try:
        for line in Path("/etc/os-release").read_text().splitlines():
            key, _, value = line.partition("=")
            release[key] = value.strip('"')
        minutes = int(float(Path("/proc/uptime").read_text().split()[0]) // 60)
    except (OSError, ValueError):
        minutes = 0
    hours, minutes = divmod(minutes, 60)
    return [["System", release.get("PRETTY_NAME", "Linux")], ["Kernel", os.uname().release],
            ["Up", f"{hours} h {minutes} min" if hours else f"{minutes} min"]]


def disk():
    space = os.statvfs("/")
    return 1 - space.f_bavail / space.f_blocks if space.f_blocks else 0


batteries = sorted(glob.glob("/sys/class/power_supply/BAT*/capacity"))
lights = sorted(glob.glob("/sys/class/leds/*capslock/brightness"))
print(json.dumps({"sessions": sessions(), "users": users(), "host": socket.gethostname(),
                  "caps": lights[0] if lights else "",
                  "facts": facts(), "disk": disk(), "battery": batteries[0] if batteries else ""}))
