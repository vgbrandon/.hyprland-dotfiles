# Config de fish (gestionada con chezmoi: ~/.hyprland-dotfiles)
# Las integraciones (prompt, herramientas, abreviaturas) viven en conf.d/,
# que fish carga automáticamente antes de este archivo.

set -gx EDITOR nvim
set -gx VISUAL nvim

if status is-interactive
    # Sin mensaje de bienvenida
    set -g fish_greeting
end
