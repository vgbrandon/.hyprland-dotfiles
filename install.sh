#!/usr/bin/env bash
# Instalación en un solo paso:
#   bash <(curl -fsSL https://raw.githubusercontent.com/vgbrandon/.hyprland-dotfiles/main/install.sh)
#
# Usa `bash <(...)` (no `curl | bash`) para que los prompts de chezmoi, sudo
# y la passphrase de age puedan leer del teclado.
set -euo pipefail

REPO="https://github.com/vgbrandon/.hyprland-dotfiles.git"
SOURCE_DIR="${HOME}/.hyprland-dotfiles"

info() { printf '\e[1;34m::\e[0m %s\n' "$*"; }
die()  { printf '\e[1;31merror:\e[0m %s\n' "$*" >&2; exit 1; }

[[ -f /etc/arch-release ]]   || die "Estos dotfiles son solo para Arch Linux."
[[ ${EUID} -ne 0 ]]          || die "Ejecútalo como tu usuario normal, no como root."
command -v sudo >/dev/null   || die "Se necesita sudo."
[[ -t 0 ]]                   || die "Se necesita una terminal interactiva: usa bash <(curl -fsSL ...)."

info "Actualizando el sistema e instalando git y chezmoi"
sudo pacman -Syu --needed --noconfirm git chezmoi

if [[ -d "${SOURCE_DIR}/.git" ]]; then
    info "Los dotfiles ya existen en ${SOURCE_DIR}: actualizando el repo"
    git -C "${SOURCE_DIR}" pull --ff-only
elif [[ -e "${SOURCE_DIR}" ]]; then
    die "${SOURCE_DIR} existe pero no es un repo git; muévelo y vuelve a intentarlo."
fi

# init clona si hace falta y (re)genera la config de chezmoi: pregunta solo
# lo que no esté ya guardado en ~/.config/chezmoi/chezmoi.toml.
info "Aplicando dotfiles"
chezmoi init --apply --source "${SOURCE_DIR}" "${REPO}"

info "Listo. Reinicia la sesión para aplicar todos los cambios."
