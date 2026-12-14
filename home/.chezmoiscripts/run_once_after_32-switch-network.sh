#!/usr/bin/env bash
# El módulo de red de quickshell solo habla con NetworkManager; si los dos gestores manejan la misma interfaz, se pelean.
set -euo pipefail

pacman -Qq networkmanager >/dev/null 2>&1 || { echo "!! networkmanager no está instalado; no se toca la red"; exit 0; }
systemctl is-active --quiet NetworkManager.service && exit 0

echo ":: Cambiando systemd-networkd por NetworkManager (la red se corta unos segundos)"
sudo systemctl enable NetworkManager.service
sudo systemctl disable systemd-networkd.service systemd-networkd.socket systemd-networkd-wait-online.service
# Si NetworkManager no arranca, ~/.local/bin/network-rescue devuelve la red anterior.
# Todos los sockets de networkd lo reactivan al pararlo, de ahí que se paren antes que el servicio.
sudo systemctl stop systemd-networkd.socket systemd-networkd-varlink.socket systemd-networkd-resolve-hook.socket systemd-networkd-varlink-metrics.socket
sudo systemctl stop systemd-networkd.service
sudo systemctl start NetworkManager.service || { echo "!! NetworkManager no arrancó: ejecuta network-rescue"; exit 1; }
