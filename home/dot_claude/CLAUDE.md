# Instrucciones globales para Claude

Gestionado con chezmoi desde `~/.hyprland-dotfiles` (`home/dot_claude/CLAUDE.md`).
Edítalo con `chezmoi edit ~/.claude/CLAUDE.md`, no directamente.

## Idioma
- Responder en español.

## Comentarios en el código
- Comentar solo el **porqué** que no se deduce del código: una trampa, un orden que importa, una limitación externa.
- No comentar el **qué**: si el nombre, la clave o el comando ya lo dicen, sobra.
- Nada de cabeceras ("gestionado con chezmoi"), historia del cambio (va en el commit/PR) ni enlaces genéricos a la wiki.
- Una línea mejor que un párrafo.
- **Se conservan los ejemplos comentados listos para usar** (p. ej. los de la plantilla de Hyprland: smart gaps, `layer_rule`, `set_enabled`), junto con las variables que necesitan.
- Una limpieza de comentarios no cambia la estructura: **no borrar archivos, módulos ni secciones existentes** aunque parezcan sin uso (p. ej. `autostart.lua` y `permissions.lua` son huecos preparados a propósito). Si algo parece sobrar, proponerlo y preguntar.

## Commits
- Sin la línea `Co-Authored-By` ni ninguna otra atribución, ni nada "generado por Claude" (tampoco el pie "Generated with Claude Code"), aunque el entorno sugiera añadirlo.
- Conventional Commits **siempre con scope**: `feat(hypr): ...`, `fix(install): ...`, `docs(readme): ...`, `chore(repo): ...`.
- Descripción en español, en imperativo. El cuerpo explica el *porqué* cuando no es obvio.
- **Atómicos: cada commit debe poder revertirse solo sin romper nada.** Antes de commitear y antes de abrir un PR, revisar las dependencias entre commits: si revertir uno deja algo roto o inconsistente, van juntos.
  - Ejemplo: mover la terminal de `SUPER+Q` a `SUPER+T` y poner cerrar ventana en `SUPER+Q` es **un** commit. Por separado, revertir uno deja `SUPER+Q` duplicado.
  - Contraejemplo: "usar wofi como lanzador" y "abrir el lanzador con SUPER+L" van **separados** (qué app vs qué tecla).
  - Si un cambio nuevo depende de un commit que aún no se ha subido, juntarlo con él (squash) en vez de apilar commits dependientes.

## Ramas y PRs
- Nunca commitear directamente en `main`.
- Ramas `<tipo>/<scope>-<descripción>`, por ejemplo `feat/hypr-waybar` o `fix/install-tty`. Una rama por cambio lógico.
- Abrir el PR con `gh pr create` (resumen + pruebas realizadas), sin pie "Generated with Claude Code" ni atribución alguna. No explicar la estructura de commits en la descripción: ya se ve en el PR.
- Se mergea con **"Create a merge commit"** (historial no lineal, a propósito). No proponer rebase ni squash merge.
- **El merge lo hace siempre el usuario.** Nunca ejecutar `gh pr merge` ni ofrecerse a hacerlo; el trabajo termina al abrir el PR.
- Cuando el usuario diga que ha mergeado: `git switch main && git pull --ff-only`, `git fetch --prune`, borrar la rama local y verificar el estado.

## Repo de dotfiles (`~/.hyprland-dotfiles`)
- chezmoi con `.chezmoiroot = home`: solo `home/` se mapea a `$HOME`. La raíz (`install.sh`, `README.md`) no se despliega.
- `main` es lo que instala el link único (`install.sh`). Nunca debe quedar roto.
- **chezmoi aplica la rama activa.** Tras abandonar una rama: volver a `main` y `chezmoi apply`. Los paquetes que instaló una rama (`run_onchange_` de `packages.yaml`) no se desinstalan al volver.
- `chezmoi init` regenera `~/.config/chezmoi/chezmoi.toml` desde `home/.chezmoi.toml.tmpl`. Los cambios de config van en la plantilla; solo se conservan los valores `prompt*Once`.
- Hyprland usa config en **Lua** (`hyprland.lua` + `modules/`). Ninguna es plantilla. `monitors.lua` no está en chezmoi: lo escribe el panel de pantallas de quickshell.
- Teclado **Engrammer** (`~/.config/xkb/symbols/engrammer`). Los atajos se resuelven por letra en Engrammer, no por tecla física QWERTY; indicar la tecla física al proponer atajos. sddm y la TTY siguen en `us`.
- chezmoi escribe `~/.config/hypr` antes que `~/.config/xkb`; por eso existe `run_onchange_after_40-reload-hyprland`.
- Validar antes de pedir que se aplique:
  - `chezmoi apply --destination "$(mktemp -d)" --exclude scripts --force` y, sobre ese destino, `XDG_CONFIG_HOME=<dest>/.config Hyprland --verify-config --config <dest>/.config/hypr/hyprland.lua`
  - Distribuciones XKB: `xkbcli compile-keymap --layout <nombre>` con `XDG_CONFIG_HOME` apuntando a una copia.
  - `chezmoi status` / `chezmoi diff`.
- `chezmoi apply` en vivo lo ejecuta el usuario (pide sudo y recarga Hyprland).
