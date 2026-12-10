local programs = require("modules.programs")

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
-- hl.on("hyprland.start", function ()
--   hl.exec_cmd(programs.terminal)
--   hl.exec_cmd("nm-applet")
--   hl.exec_cmd("waybar & hyprpaper & firefox")
-- end)

hl.on("hyprland.start", function ()
    -- restore falla si el daemon aún no responde.
    hl.exec_cmd("uwsm app -- sh -c 'awww-daemon & until awww query >/dev/null 2>&1; do sleep 0.2; done; awww restore'")
end)

hl.on("hyprland.start", function ()
    hl.exec_cmd("uwsm app -- qs")
end)
