# Fcitx5 Vietnamese Input Setup for GNOME Wayland

This note records a one-shot setup for Vietnamese input on GNOME Wayland with Fcitx5 and Unikey.

It also fixes the case where Vietnamese input already works in apps such as Chrome, but Fcitx5 still shows this login popup:

```text
Wayland Diagnose
It is recommended to install Input Method Panel GNOME Shell Extensions...
```

## Environment

Tested on:

- Ubuntu GNOME session
- GNOME Shell 50.1
- Wayland
- Fcitx5 5.1.19
- fcitx5-unikey

## What Was Happening

Fcitx5 was already working for Vietnamese input, but GNOME Wayland still needed the `Input Method Panel` GNOME Shell extension, also known as `kimpanel`, so Fcitx5 could provide its input method popup inside GNOME Shell surfaces such as Activities search.

## Final Fix

The working setup has these pieces:

1. Fcitx5 and Vietnamese engine packages:

```text
fcitx5
fcitx5-unikey
fcitx5-frontend-gtk3
fcitx5-frontend-gtk4
fcitx5-frontend-qt5
fcitx5-frontend-qt6
```

2. Fcitx5 autostart:

```text
~/.config/autostart/fcitx5.desktop
```

3. Fcitx5 environment variables in `~/.config/environment.d/90-fcitx5.conf`:

```ini
GTK_IM_MODULE=fcitx
QT_IM_MODULE=fcitx
XMODIFIERS=@im=fcitx
```

4. GTK XSettings override:

```bash
gsettings set org.gnome.settings-daemon.plugins.xsettings overrides "{'Gtk/IMModule':<'fcitx'>}"
```

5. GNOME Shell extension:

```text
kimpanel@kde.org
```

Installed from:

```text
https://extensions.gnome.org/extension/261/kimpanel/
```

For GNOME Shell 50, version `91` of the extension was used:

```text
https://extensions.gnome.org/extension-data/kimpanelkde.org.v91.shell-extension.zip
```

## Use The Script

Run:

```bash
./fix-fcitx5-gnome-wayland.sh
```

Then log out and log back in. On Wayland, GNOME Shell usually needs a new login session to load a newly installed extension.

## Verify

After logging back in:

```bash
echo "$XDG_SESSION_TYPE"
cat ~/.config/environment.d/90-fcitx5.conf
gsettings get org.gnome.settings-daemon.plugins.xsettings overrides
gsettings get org.gnome.shell enabled-extensions
gnome-extensions info kimpanel@kde.org
```

Expected signs:

- `XDG_SESSION_TYPE` is `wayland`.
- `fcitx5` and `fcitx5-unikey` are installed.
- `90-fcitx5.conf` contains `GTK_IM_MODULE=fcitx`, `QT_IM_MODULE=fcitx`, and `XMODIFIERS=@im=fcitx`.
- GTK override contains `Gtk/IMModule` set to `fcitx`.
- `enabled-extensions` contains `kimpanel@kde.org`.
- The Fcitx5 Wayland Diagnose popup no longer appears after login.

## GitHub Notes

To publish this folder to GitHub from a fresh Ubuntu system, install `git` and optionally GitHub CLI:

```bash
sudo apt update
sudo apt install git gh
gh auth login
```

Then create and push a repo:

```bash
cd ~/fcitx5-gnome-wayland-fix
git init
git add README.md fix-fcitx5-gnome-wayland.sh
git commit -m "Document Fcitx5 GNOME Wayland fix"
gh repo create fcitx5-gnome-wayland-fix --public --source=. --remote=origin --push
```

## References

- Fcitx5 Wayland GNOME guide: https://fcitx-im.org/wiki/Using_Fcitx_5_on_Wayland#GNOME
- GNOME Shell extension: https://extensions.gnome.org/extension/261/kimpanel/
