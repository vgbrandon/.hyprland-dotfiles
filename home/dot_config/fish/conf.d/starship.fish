# Prompt: Starship (config en ~/.config/starship.toml)
if status is-interactive; and command -q starship
    starship init fish | source
end
