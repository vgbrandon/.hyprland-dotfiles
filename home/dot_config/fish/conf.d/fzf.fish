# fzf: búsqueda difusa
#   Ctrl+R  historial de comandos
#   Ctrl+T  insertar ruta de archivo
#   Alt+C   cambiar a una carpeta
if status is-interactive; and command -q fzf
    # Usar fd (respeta .gitignore y es más rápido) si está disponible
    if command -q fd
        set -gx FZF_DEFAULT_COMMAND 'fd --type f --hidden --exclude .git'
        set -gx FZF_CTRL_T_COMMAND $FZF_DEFAULT_COMMAND
        set -gx FZF_ALT_C_COMMAND 'fd --type d --hidden --exclude .git'
    end
    fzf --fish | source
end
