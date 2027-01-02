# .hyprland-dotfiles

Dotfiles de Hyprland para Arch Linux, gestionados con [chezmoi](https://chezmoi.io).

## Instalación

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/vgbrandon/.hyprland-dotfiles/main/install.sh)
```

En el primer arranque pregunta el perfil de la máquina (`desktop` / `laptop`), el nombre y email de git, y la passphrase de la clave age. Si lo vuelves a ejecutar, solo actualiza.

## Estructura

```
install.sh              # bootstrap (el link de arriba)
.chezmoiroot            # -> home: solo home/ se mapea a $HOME
home/
  .chezmoi.toml.tmpl    # prompts, sourceDir, cifrado age
  .chezmoiignore        # exclusiones por perfil
  .chezmoidata/         # packages.yaml, services.yaml, theme.yaml
  .chezmoiscripts/      # 00 clave age -> 10 paru -> 20 paquetes -> 30 servicios -> 60 matiz
  key.txt.age           # clave privada age cifrada con passphrase
  dot_config/hypr/      # hyprland.lua + modules/
matiz/                  # generador de temas en Rust
```

## Uso diario

| Tarea | Comando |
|---|---|
| Editar un archivo gestionado | `chezmoi edit ~/.config/hypr/modules/binds.lua` |
| Traer cambios hechos a mano en `$HOME` | `chezmoi re-add` |
| Ver qué cambiaría | `chezmoi diff` |
| Aplicar | `chezmoi apply` |
| Añadir un secreto | `chezmoi add --encrypt ~/.ssh/id_ed25519` |
| Actualizar desde GitHub | `chezmoi update` |

- **Paquetes nuevos**: añádelos a `home/.chezmoidata/packages.yaml`; el siguiente `chezmoi apply` los instala.
- **Monitores**: se configuran desde el panel de pantallas de quickshell, que escribe `~/.config/hypr/modules/monitors.lua` (fuera de chezmoi).
- **Teclado**: distribución [Engrammer](https://github.com/sunaku/engrammer) (copia propia en `home/dot_config/xkb/symbols/engrammer`), activada en `modules/input.lua`. Solo aplica dentro de Hyprland: sddm y la TTY siguen en `us`.
  - Si la distribución no compila, Hyprland vuelve a `us` y muestra el error en pantalla.
  - Recuperación: `Ctrl+Alt+F2` (TTY en `us`), cambia `kb_layout` a `"us"` en `~/.hyprland-dotfiles/home/dot_config/hypr/modules/input.lua` y ejecuta `chezmoi apply`.
- **Tema**: [matiz](matiz/README.md) saca los colores de quickshell, Zed, kitty, GTK, Qt y Firefox del fondo de pantalla cada vez que se cambia desde el carrusel. Hasta elegir el primer fondo, quickshell usa sus colores por defecto y Zed no encuentra el tema «Matiz».
  - Firefox: abre el navegador una vez, ejecuta `chezmoi apply` y reinícialo; antes no existe el perfil donde van los estilos.
  - `modules/colors.lua` sigue reservado para los colores de Hyprland.
