#!/usr/bin/env bash
# Usa fish como shell de login. Se ejecuta en cada `chezmoi apply`, pero solo
# actúa si el shell actual no es fish (si chsh falla, se reintenta la próxima vez).
set -euo pipefail

fish_path="$(command -v fish || true)"
if [[ -z "$fish_path" ]]; then
    echo ":: fish no está instalado; se mantiene el shell actual."
    exit 0
fi

current="$(getent passwd "$(id -un)" | cut -d: -f7)"
[[ "$current" == "$fish_path" ]] && exit 0

if ! grep -qx "$fish_path" /etc/shells; then
    echo ":: $fish_path no está en /etc/shells; no se puede usar con chsh." >&2
    exit 0
fi

echo ":: Cambiando el shell de login a fish (pide tu contraseña)"
if ! chsh -s "$fish_path"; then
    echo ":: chsh falló; se reintentará en el próximo chezmoi apply." >&2
    exit 0
fi
echo "   Se aplica en el próximo inicio de sesión."
