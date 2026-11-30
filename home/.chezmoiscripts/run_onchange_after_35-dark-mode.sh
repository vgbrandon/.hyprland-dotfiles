#!/usr/bin/env bash
# En Wayland GTK lee gsettings, no settings.ini.
set -euo pipefail

command -v gsettings >/dev/null 2>&1 || exit 0

echo ":: Aplicando modo oscuro"
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'
