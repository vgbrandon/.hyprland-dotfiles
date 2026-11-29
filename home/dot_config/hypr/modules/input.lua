-- See https://wiki.hypr.land/configuring/core/config-options/#input

hl.config({
    input = {
        -- Engrammer: ~/.config/xkb/symbols/engrammer (gestionado por chezmoi).
        -- Si no compila, Hyprland vuelve a "us" y muestra un error en pantalla.
        kb_layout  = "engrammer",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,

        sensitivity = 0, -- -1.0 - 1.0, 0 means no modification.

        touchpad = {
            natural_scroll = false,
        },
    },
})

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace"
})

-- Example per-device config
-- See https://wiki.hypr.land/configuring/core/devices/ for more
hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})
