# Niralia

A desktop shell for [niri](https://github.com/YaLTeR/niri), made with
[Quickshell](https://quickshell.org). Bar, dock, widgets, notifications, menus,
wallpapers, settings and a login screen that share one look, with colors taken
from your wallpaper.

![The desktop with widgets and the bar](screenshots/desktop.jpg)

| Dock | Settings |
| --- | --- |
| ![Command dock above the bar](screenshots/dock.jpg) | ![Appearance settings](screenshots/settings.jpg) |

| Moving parts of the bar | Login screen |
| --- | --- |
| ![Bar layout editing](screenshots/edit-bar.jpg) | ![Login screen](screenshots/login.jpg) |

### Wallpapers

All colors come from the wallpaper, still or animated.

| [Columbina: Moonlit Requiem](https://motionbgs.com/columbina-moonlit-requiem) | [Winter Loneliness](https://motionbgs.com/winter-loneliness) |
| --- | --- |
| ![Niralia with Columbina: Moonlit Requiem](screenshots/columbina-moonlit-requiem.jpg) | ![Niralia with Winter Loneliness](screenshots/winter-loneliness.jpg) |

| [Lan Yan](https://motionbgs.com/lan-yan-genshin-impact) | [Skirk's Astral Dance](https://motionbgs.com/skirks-astral-dance) |
| --- | --- |
| ![Niralia with Lan Yan](screenshots/lan-yan-genshin-impact.jpg) | ![Niralia with Skirk's Astral Dance](screenshots/skirks-astral-dance.jpg) |

| [Nahida Forest Daydream](https://motionbgs.com/nahida-gi) | [Hanzo Underwater](https://motionbgs.com/hanzo-underwater) |
| --- | --- |
| ![Niralia with Nahida Forest Daydream](screenshots/nahida-gi.jpg) | ![Niralia with Hanzo Underwater](screenshots/hanzo-underwater.jpg) |

The default is [Columbina Wings of Judgment](https://motionbgs.com/gi-columbina). All of them are from Motion
Backgrounds and belong to their artists. The files are not part of this repository.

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

The first installation downloads the default wallpaper (23 MB) from Motion Backgrounds.
Without a connection, a still picture that comes with Niralia is used.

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

### Font and cursor

Pick a font, or install others from font files, archives or the ones already on your
computer. The missing fonts of the built-in list can be installed with one click.

Eight cursor themes are included: Bibata Modern Classic and Ice, Breeze, BreezeX Rosé
Pine, Capitaine, Catppuccin Mocha Lavender, Nordzy and Phinger. Import others as an
archive or folder, and set the size there too. Cursor values in your niri files win.

### Bar

Turn on editing with the bar button in the dock, or `niralia bar`. Drag elements
between left, center and right, or into the shelf to hide them. Escape ends it.

### Widgets

Clock, system, media, lyrics, visualiser, weather, calendar, to-do, note, timer,
volume, battery, mascot, shortcuts, and pictures or GIFs. They sit on the wallpaper,
never affect tiling, and stop working while windows cover them. Edit them with the
widget button in the dock, or `niralia widgets`.

The mascot can say notifications in a speech bubble instead of the usual popups, stay
on top of windows while clicks pass through it, and tell the weather, time, current
song, or CPU, GPU or RAM usage when clicked.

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

Videos larger than the screen are played from a smaller copy, made with ffmpeg in the
background and kept in `~/.cache/niralia/clips`. The original is not changed.
**Fit videos to the screen** in the settings turns this off.

![Wallpaper gallery](screenshots/wallpapers.jpg)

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

There is no account and no telemetry. The installer downloads programs and the
default wallpaper. After that, three features use the internet:

- The lyrics widget, which is on the desktop by default, sends the title and artist
  of the playing song to [LRCLIB](https://lrclib.net). Remove the widget to stop it.
- The weather widget, and a mascot set to tell the weather, send the city you type to
  [Open-Meteo](https://open-meteo.com).
- The gallery contacts Wallhaven when you open that tab.

Niri does not report how far a workspace is scrolled. To know which widgets are covered,
`niralia-view` looks for window edges in a strip across the middle of the screen. The
picture stays in memory and is never saved or sent.

## Third-party parts

- [DotMatrix](https://github.com/Gissio/font_DotMatrix) with added icons, under the
  SIL Open Font License (`home/.local/share/fonts/DotMatrixIcons/OFL.txt`)
- [Material Design Icons](https://pictogrammers.com/library/mdi/) in the session menu,
  under the license next to them
- Eight cursor themes under their own licenses, with sources listed in
  `home/.local/share/niralia/cursors/README.md`
- [Simple Icons](https://simpleicons.org) (CC0) and Material Design Icons in the app
  launcher, with their licenses in `home/.local/share/niralia/icons/RofiWhite.tar.xz`.
  Brand logos belong to their owners.
- Mascot faces are kaomoji
