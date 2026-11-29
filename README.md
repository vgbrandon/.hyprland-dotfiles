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
  .chezmoidata/         # packages.yaml, services.yaml, hosts.yaml, theme.yaml
  .chezmoiscripts/      # 00 clave age -> 10 paru -> 20 paquetes -> 30 servicios
  key.txt.age           # clave privada age cifrada con passphrase
  dot_config/hypr/      # hyprland.lua + modules/ (monitors.lua.tmpl es el único templado)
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
- **Monitores**: edita `home/.chezmoidata/hosts.yaml`.
- **Tema**: reservado (`theme.yaml` + `modules/colors.lua`) para un generador propio.
