# zoxide: `z <parte del nombre>` salta a carpetas visitadas a menudo;
# `zi` permite elegir de forma interactiva (con fzf).
if status is-interactive; and command -q zoxide
    zoxide init fish | source
end
