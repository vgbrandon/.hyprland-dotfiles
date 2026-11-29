if not status is-interactive
    return
end

if command -q eza
    alias ls 'eza --icons --group-directories-first'
    alias l 'eza --icons --group-directories-first'
    alias ll 'eza -l --icons --git --group-directories-first'
    alias la 'eza -la --icons --git --group-directories-first'
    alias lt 'eza --tree --level=2 --icons'
end

if command -q bat
    alias cat bat
end
