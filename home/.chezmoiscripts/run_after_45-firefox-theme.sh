#!/usr/bin/env bash
# run_after (no onchange): el perfil no existe hasta abrir Firefox por primera vez, y su carpeta tiene un nombre al azar.
set -euo pipefail

source_dir="$HOME/.config/matiz/firefox"
pref='user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);'

for root in "$HOME/.config/mozilla/firefox" "$HOME/.mozilla/firefox"; do
    [[ -f "$root/profiles.ini" ]] || continue
    # [Install…] guarda el perfil que abre Firefox; Default=1 en [Profile…] es de versiones antiguas.
    name="$(sed -n '/^\[Install/,/^\[/s/^Default=//p' "$root/profiles.ini" | head -n1)"
    profile="$root/$name"
    [[ -n "$name" && -d "$profile" ]] || continue

    changed=0
    mkdir -p "$profile/chrome"
    for sheet in userChrome.css userContent.css; do
        link="$profile/chrome/$sheet"
        [[ "$(readlink "$link" || true)" == "$source_dir/$sheet" ]] && continue
        if [[ -e "$link" && ! -L "$link" ]]; then
            echo "!! $link ya existe y no es de estos dotfiles; no se toca." >&2
            continue
        fi
        ln -sfn "$source_dir/$sheet" "$link"
        changed=1
    done
    if ! grep -qxF "$pref" "$profile/user.js" 2>/dev/null; then
        echo "$pref" >> "$profile/user.js"
        changed=1
    fi
    if (( changed )); then
        echo ":: Tema de Firefox instalado; reinícialo para verlo."
    fi
done
