#!/usr/bin/env bash
# Modo oscuro por defecto.
# En Wayland las apps GTK leen gsettings (no settings.ini), y el portal
# xdg-desktop-portal-gtk expone `color-scheme` al resto (Firefox, libadwaita...).
# Se re-ejecuta cuando cambia este script.
set -euo pipefail

command -v gsettings >/dev/null 2>&1 || exit 0

echo ":: Aplicando modo oscuro"
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'
