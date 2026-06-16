#!/usr/bin/env bash
set -euo pipefail

EXT_UUID="kimpanel@kde.org"
EXT_URL="https://extensions.gnome.org/extension-data/kimpanelkde.org.v91.shell-extension.zip"
ZIP_PATH="/tmp/kimpanel-v91.shell-extension.zip"
ENV_DIR="${HOME}/.config/environment.d"
ENV_FILE="${ENV_DIR}/90-fcitx5.conf"
AUTOSTART_DIR="${HOME}/.config/autostart"
AUTOSTART_FILE="${AUTOSTART_DIR}/fcitx5.desktop"

log() {
  printf '[fcitx5-fix] %s\n' "$1"
}

need_command() {
  if ! command -v "$1" >/dev/null 2>&1; then
    printf 'Missing command: %s\n' "$1" >&2
    printf 'Install the required package and run this script again.\n' >&2
    exit 1
  fi
}

run_sudo() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
  else
    sudo "$@"
  fi
}

backup_file() {
  local file="$1"
  if [ -f "$file" ]; then
    cp -a "$file" "${file}.bak.$(date +%Y%m%d-%H%M%S)"
  fi
}

install_fcitx_packages() {
  if command -v fcitx5 >/dev/null 2>&1 && fcitx5 --version >/dev/null 2>&1; then
    log "Fcitx5 is already installed."
    return
  fi

  log "Fcitx5 is missing. Installing Fcitx5 and Vietnamese input packages."

  if command -v apt-get >/dev/null 2>&1; then
    run_sudo apt-get update
    run_sudo apt-get install -y \
      fcitx5 \
      fcitx5-unikey \
      fcitx5-frontend-gtk3 \
      fcitx5-frontend-gtk4 \
      fcitx5-frontend-qt5 \
      fcitx5-frontend-qt6 \
      fcitx5-config-qt \
      im-config
    return
  fi

  if command -v dnf >/dev/null 2>&1; then
    run_sudo dnf install -y \
      fcitx5 \
      fcitx5-unikey \
      fcitx5-gtk \
      fcitx5-qt \
      fcitx5-configtool
    return
  fi

  if command -v pacman >/dev/null 2>&1; then
    run_sudo pacman -S --needed \
      fcitx5 \
      fcitx5-unikey \
      fcitx5-gtk \
      fcitx5-qt \
      fcitx5-configtool
    return
  fi

  if command -v zypper >/dev/null 2>&1; then
    run_sudo zypper install -y \
      fcitx5 \
      fcitx5-unikey \
      fcitx5-gtk \
      fcitx5-qt \
      fcitx5-configtool
    return
  fi

  printf 'Unsupported package manager. Install Fcitx5 and fcitx5-unikey manually, then run this script again.\n' >&2
  exit 1
}

write_fcitx_autostart() {
  log "Writing Fcitx5 autostart entry."
  mkdir -p "$AUTOSTART_DIR"
  backup_file "$AUTOSTART_FILE"
  cat >"$AUTOSTART_FILE" <<'EOF'
[Desktop Entry]
Type=Application
Name=Fcitx 5
Exec=fcitx5 -d -r
TryExec=fcitx5
NoDisplay=true
X-GNOME-Autostart-enabled=true
EOF
}

append_extension_if_needed() {
  local current
  current="$(gsettings get org.gnome.shell enabled-extensions)"

  if printf '%s\n' "$current" | grep -Fq "'${EXT_UUID}'"; then
    log "GNOME extension already enabled: ${EXT_UUID}"
    return
  fi

  if [ "$current" = "@as []" ] || [ "$current" = "[]" ]; then
    gsettings set org.gnome.shell enabled-extensions "['${EXT_UUID}']"
    return
  fi

  python3 - "$current" "$EXT_UUID" <<'PY'
import ast
import subprocess
import sys

current = sys.argv[1]
uuid = sys.argv[2]
items = ast.literal_eval(current.replace("@as ", "", 1))
if uuid not in items:
    items.append(uuid)
subprocess.run(
    ["gsettings", "set", "org.gnome.shell", "enabled-extensions", repr(items)],
    check=True,
)
PY
}

need_command curl
need_command unzip
need_command gsettings
need_command gnome-extensions
need_command python3

if [ "$(id -u)" -ne 0 ]; then
  need_command sudo
fi

install_fcitx_packages

log "Writing Fcitx5 environment variables."
mkdir -p "$ENV_DIR"
backup_file "$ENV_FILE"
cat >"$ENV_FILE" <<'EOF'
GTK_IM_MODULE=fcitx
QT_IM_MODULE=fcitx
XMODIFIERS=@im=fcitx
EOF

write_fcitx_autostart

log "Setting GTK IMModule override to fcitx."
gsettings set org.gnome.settings-daemon.plugins.xsettings overrides "{'Gtk/IMModule':<'fcitx'>}"

log "Downloading kimpanel GNOME Shell extension."
curl -L -o "$ZIP_PATH" "$EXT_URL"

log "Installing kimpanel GNOME Shell extension."
gnome-extensions install --force "$ZIP_PATH"

log "Enabling kimpanel GNOME Shell extension."
append_extension_if_needed

log "Current enabled extensions:"
gsettings get org.gnome.shell enabled-extensions

log "Done. Log out and log back in so GNOME Shell loads ${EXT_UUID}."
