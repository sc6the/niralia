# Niralia

A desktop shell for [niri](https://github.com/YaLTeR/niri), made with
[Quickshell](https://quickshell.org). Bar, dock, widgets, notifications, menus,
wallpapers, settings and a login screen that share one look, with colors taken
from your wallpaper.

![The desktop with widgets and the bar](screenshots/desktop.png)

| Dock | Settings |
| --- | --- |
| ![Command dock above the bar](screenshots/dock.png) | ![Appearance settings](screenshots/settings.png) |

| Moving parts of the bar | Login screen |
| --- | --- |
| ![Bar layout editing](screenshots/edit-bar.png) | ![Login screen](screenshots/login.png) |

The same shell with another wallpaper, font and bar layout:

![Niralia in blue and red, set up with a personal wallpaper](screenshots/personal.png)

## Install

Niralia needs Arch Linux or a system based on it, such as CachyOS.

```sh
git clone https://github.com/sc6the/niralia
cd niralia
./install.sh
```

The script shows what it will do and asks once. It checks which programs are
missing and installs only those. One of them can come from the AUR. If neither
`yay` nor `paru` is there, it sets up `yay` first.

| Option | |
| --- | --- |
| `--dry-run` | Only show what would change |
| `--optional` | Also install nirimod, Thunar, btop, more fonts and other extras |
| `--login` | Also set up the login screen |
| `--typing` | Also set up the key press counter for the mascot |
| `--yes` | Do not ask |
| `--no-packages` | Do not install programs |

Files that are replaced, including your niri configuration, are kept in
`~/.local/state/niralia/backups`. Copy monitor and keyboard settings from there
to `~/.config/niri/cfg`.

To update, run `git pull` and `./install.sh` again. Settings stay, and so do
niri, Foot, Rofi and GTK files that you changed. `./uninstall.sh` puts the
previous files back. `niralia doctor` lists what is installed and what is missing.

## Settings

Open them with Super + Comma, from the dock, or with `niralia settings`.

Rounding, gaps, opacity, blur, shadow and animation length are shared by the whole
shell. Under Appearance, each part (windows, bar, menus, widgets, notifications,
launcher, session menu, lock screen, login screen) can stop following and use its
own values.

The file is `~/.config/niralia/settings.json`. It holds only what you changed.
About has buttons to export, import and reset it.

### Bar

Turn on editing with the bar button in the dock, or `niralia bar`. Drag elements
between left, center and right, or into the shelf to hide them. Escape ends it.

### Widgets

Clock, system, media, lyrics, visualiser, weather, calendar, to-do, note, timer,
volume, battery, mascot, shortcuts, and pictures or GIFs. They sit on the wallpaper,
never affect tiling, and stop working while windows cover them. Edit them with the
widget button in the dock, or `niralia widgets`.

### niri and nirimod

The shared look goes into a read-only file that niri reads first. Your own files in
`~/.config/niri/cfg` come after it, so anything set there or with
[nirimod](https://github.com/srinivasr/nirimod) wins, and the shell follows it.
Settings has a page that opens nirimod, lists which values it changed, turns those
changes off and on again, and goes back to the shell's defaults.

## Shortcuts

| Input | Action |
| --- | --- |
| Hover or click the mascot | Open the dock, or keep it open |
| Super + D | Apps |
| Super + Return | Terminal |
| Super + T | Files |
| Super + Comma | Settings |
| Super + K | All shortcuts |
| Super + C, Super + V | Copy and paste in any app |
| Super + Shift + D | Show or hide the desktop on this workspace |
| Super + Ctrl + W | Windows |
| Super + Shift + W | Wallpapers |
| Super + Shift + P | Session menu |

`niralia` without arguments lists the commands for scripts.

## Wallpapers

The gallery shows pictures and videos from `~/Pictures/Wallpapers`, and can search
[Wallhaven](https://wallhaven.cc). `niralia-theme apply FILE` sets one from a script.

![Wallpaper gallery](screenshots/wallpapers.png)

## Login screen

`./install.sh --login` replaces the current login screen with greetd and the one
shown above. The previous one stays installed. If the new one fails to start three
times, the previous one takes over by itself. To switch by hand, also from a text
console (Ctrl + Alt + F3):

```sh
sudo niralia-login previous
sudo niralia-login greetd
```

`niralia-greeter-preview` shows it in a window without changing anything.

## Mascot typing

The mascot types along with you. Without the optional service it reacts to every key.
With `--typing`, a system service ignores shortcuts. It has to read keyboard events
for that, and publishes only a running count in `/run/niralia-typing/count`, never
which keys were pressed. It runs as an unprivileged user without network access.

## Privacy

There is no account and no telemetry. Three features use the internet:

- The lyrics widget, which is on the desktop by default, sends the title and artist
  of the playing song to [LRCLIB](https://lrclib.net). Remove the widget to stop it.
- The weather widget sends the city you type into it to
  [Open-Meteo](https://open-meteo.com).
- The gallery contacts Wallhaven when you open that tab.

## Third-party parts

- [DotMatrix](https://github.com/Gissio/font_DotMatrix) with added icons, under the
  SIL Open Font License (`home/.local/share/fonts/DotMatrixIcons/OFL.txt`)
- [Material Design Icons](https://pictogrammers.com/library/mdi/) in the session menu,
  under the license next to them
- Mascot faces are kaomoji
