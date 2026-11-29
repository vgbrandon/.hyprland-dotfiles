-- Hyprland config (gestionada con chezmoi: ~/.hyprland-dotfiles)
-- Wiki: https://wiki.hypr.land/configuring/
--
-- Este archivo solo carga los módulos. Edita cada parte en modules/:
--   monitors.lua  -> generado por chezmoi según el perfil (.chezmoidata/hosts.yaml)
--   programs.lua  -> apps por defecto (terminal, gestor de archivos, menú)
--   colors.lua    -> colores (reservado para el futuro generador de temas)

require("modules.monitors")
require("modules.env")
require("modules.autostart")
require("modules.permissions")
require("modules.look")
require("modules.input")
require("modules.binds")
require("modules.rules")
