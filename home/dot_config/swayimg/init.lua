swayimg.imagelist.adjacent = true
swayimg.text.visible = false

-- Parte del monitor que puede ocupar la ventana como mucho.
local MAX = 0.8
-- Una imagen diminuta dejaría una ventana inmanejable.
local MIN = 160

local function hyprctl(args)
    local pipe = io.popen("hyprctl " .. args .. " 2>/dev/null")
    if not pipe then return "" end
    local out = pipe:read("*a")
    pipe:close()
    return out
end

local function screen()
    for block in (hyprctl("monitors") .. "\n"):gmatch("Monitor .-\n\n") do
        if block:find("focused: yes", 1, true) then
            local w, h = block:match("(%d+)x(%d+)@")
            local scale = tonumber(block:match("scale: ([%d.]+)"))
            if tonumber(block:match("transform: (%d+)")) % 2 == 1 then w, h = h, w end
            return w / scale, h / scale
        end
    end
    return 1366, 768
end

local opened = false

swayimg.viewer.on_image_change(function()
    local image = swayimg.viewer.get_image()
    if not image then return end

    local sw, sh = screen()
    local fit = math.min(1, sw * MAX / image.width, sh * MAX / image.height)
    local w = math.max(MIN, math.floor(image.width * fit))
    local h = math.max(MIN, math.floor(image.height * fit))

    if not opened then
        opened = true
        swayimg.set_window_size(w, h)
        return
    end

    -- Con la ventana ya abierta, Hyprland no atiende al tamaño que pide la aplicación.
    local active = hyprctl("activewindow")
    if active:find("class: swayimg", 1, true) and active:find("floating: 1", 1, true) and active:find("fullscreen: 0", 1, true) then
        hyprctl(("--batch 'dispatch hl.dsp.window.resize({ x = %d, y = %d }) ; dispatch hl.dsp.window.center()'"):format(w, h))
    end
end)
