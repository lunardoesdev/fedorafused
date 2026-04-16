# FedoraFused

Custom Fedora Workstation live ISO built with KIWI NG.

The image starts from a Fedora Workstation package base, then applies:

- RPM Fusion free and nonfree
- Fedora Cisco OpenH264 enablement
- Terra
- COPR `supervillain/i2pd`
- COPR `rok/cdemu`
- direct upstream VS Code RPM install
- a large bundled desktop app/tool set for creative work, capture, games, reading, backup, and development
- RPM Fusion multimedia steps
- a conservative GNOME debloat pass

## What gets added

Image-time package and repo changes install:

- `i2pd`
- `cdemu-daemon`
- `cdemu-client`
- `gcdemu`
- `vhba`
- `akmod-vhba`
- `mozilla-openh264`
- `gstreamer1-plugin-openh264`
- `clash-party`
- `mihomo-party`
- `code`
- `Zed`
- `blender`
- `gimp`
- `inkscape`
- `krita`
- `obs-studio`
- `kdenlive`
- `openshot`
- `telegram-desktop`
- `libreoffice`
- `calibre`
- `kiwix-desktop`
- `wine`
- `scummvm`
- `keepassxc`
- `gcc` / `clang` / `cmake` / `meson` / `xmake`
- `uv`
- `bun`
- `deno`
- `jj` / `jujutsu`
- `helix`
- `fastfetch`
- `vlc`
- `unrar`
- `git`
- `vim-enhanced`
- `tmux`
- `ripgrep`
- `btop`
- `curl`
- `wget`
- `p7zip`
- `p7zip-plugins`

RPM Fusion multimedia flow applied in `config.sh`:

- install RPM Fusion release packages
- enable `fedora-cisco-openh264`
- swap `ffmpeg-free` to `ffmpeg`
- run `dnf update @multimedia --setopt=install_weak_deps=False --exclude=PackageKit-gstreamer-plugin`

Direct upstream installs applied in `config.sh`:

- install RPM Fusion release RPMs by URL
- install `code` from the official VS Code RPM URL
- install Clash Party and Mihomo Party RPMs by GitHub release URL
- install `bun`, `deno`, and `jj` into `/opt` from upstream release archives
- install stable Zed from the upstream Linux tarball stream into `/opt/zed.app`

Deliberately not included:

- `mesa-va-drivers-freeworld`
- `mesa-vdpau-drivers-freeworld`
- other hardware-accelerated codec bridge packages

Removed by default:

- `gnome-software`
- `gnome-software-flatpak`
- `gnome-software-rpm-ostree`
- `gnome-tour`
- `cheese`
- `mediawriter`
- `rhythmbox`
- `totem`
- `yelp`

## Host Requirements

This repo now builds with KIWI NG, not the retired Fedora kickstart flow.

Minimum host requirement:

- `kiwi-ng` available in `PATH`

On Fedora, that usually means:

```bash
sudo dnf install kiwi-cli
```

If your host split Kiwi helpers into extra subpackages, install those as well. The build script only hard-requires a working `kiwi-ng` CLI.

## Build

Run:

```bash
./scripts/build-liveiso.sh
```

Common overrides:

```bash
RELEASEVER=43 \
ISO_NAME=fedorafused-43-x86_64.iso \
./scripts/build-liveiso.sh
```

Build output lands in:

```text
build/result/
```

## Layout

- `kiwi/fedorafused/config.xml`: KIWI NG image description
- `kiwi/fedorafused/config.sh`: post-package customization inside the image root
- `scripts/build-liveiso.sh`: KIWI build wrapper

## Customization

The main tuning points are:

1. Edit the Fedora base and image packages in `kiwi/fedorafused/config.xml`.
2. Edit repo enablement, multimedia steps, and debloat logic in `kiwi/fedorafused/config.sh`.
3. Change `RELEASEVER` or `ISO_NAME` when calling the build script.

## donate
you can donate me at https://lunardoesdev.github.io/donate/
