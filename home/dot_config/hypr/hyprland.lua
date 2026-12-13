-- Lo escribe el panel de pantallas de quickshell; sin él, Hyprland usa su configuración automática.
pcall(require, "modules.monitors")
require("modules.env")
require("modules.autostart")
require("modules.permissions")
require("modules.look")
require("modules.input")
require("modules.binds")
require("modules.rules")
