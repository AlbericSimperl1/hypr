-- Input configuration

hl.config({
    input = {
        sensitivity = 0.645,
        accel_profile = "flat",
        kb_layout = "becustom, kr",
        kb_options = "",
        -- Change speed of keyboard repeat
        repeat_rate = 40,
        repeat_delay = 250,
        -- Start with numlock on by default
        numlock_by_default = true,

        touchpad = {
            natural_scroll = true,           -- inhoud volgt je vingers, zoals macOS
            scroll_factor = 0.5,             -- lager = trager scrollen
            clickfinger_behavior = true,     -- klik met 1/2/3 vingers = links/rechts/midden
            tap_to_click = true,
            tap_button_map = "lrm",          -- tik met 1/2/3 vingers = links/rechts/midden
            tap_and_drag = true,
            drag_lock = 1,                   -- 0 uit, 1 even loslaten mag tijdens slepen, 2 vast tot je tikt
            drag_3fg = 0,                    -- 1 = 3 vingers, 2 = 4 vingers; botst met de swipes hieronder
            middle_button_emulation = false, -- links+rechts = midden; niet nodig met clickfinger
            disable_while_typing = true,
            flip_x = false,
            flip_y = false,
        },
    },
    gestures = {
        workspace_swipe_distance = 300,
        workspace_swipe_invert = false,
        workspace_swipe_cancel_ratio = 0.3,      -- standaard 0.5; lager = sneller doorschakelen
        workspace_swipe_min_speed_to_force = 15, -- standaard 30; korte flick volstaat
        workspace_swipe_create_new = false,      -- workspaces 1-9 per monitor liggen al vast
        workspace_swipe_direction_lock = true,
        workspace_swipe_direction_lock_threshold = 10,
        workspace_swipe_forever = true, -- in één swipe voorbij meerdere workspaces
        workspace_swipe_use_r = false,
        close_max_timeout = 1000,
        scrolling = {
            move_snap_to_grid = true,
            move_snap_cursor = true,
        },
    },
    -- Uncomment the section below to enable software cursors; this can help with cursor display or behavior issues
    -- cursor = {
    --     no_hardware_cursors = 1,
    -- },
})

-- Alleen de trackpad: de flat/0.645 hierboven is voor de muis
hl.device({
    name = "apple-inc.-magic-trackpad-usb-c",
    accel_profile = "adaptive",
    sensitivity = 0.6, -- -1.0 tot 1.0
    natural_scroll = false

})

hl.gesture({
    fingers = 4,
    direction = "down",
    action = function()
        hl.dispatch(hl.dsp.exec_cmd("/home/alberic/.local/bin/rishot"))
    end
})
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 4, direction = "pinchout", action = "close" })
hl.gesture({ fingers = 4, direction = "left", action = "special" }) -- scratchpad, zoals SUPER + S
hl.gesture({
    fingers = 3,
    direction = "up",
    action = function()
        hl.dispatch(hl.dsp.exec_cmd("/home/alberic/launcher/target/release/rust-launcher"))
    end
})
-- hl.gesture({ fingers = 3, direction = "pinchin", action = "fullscreen", mode = "maximize" })

-- Met modifier
hl.gesture({ fingers = 2, direction = "pinch", mods = "SUPER", action = "cursor_zoom", mode = "live" })
hl.gesture({ fingers = 3, direction = "swipe", mods = "SUPER", action = "move" })
hl.gesture({ fingers = 4, direction = "swipe", mods = "SUPER", action = "resize" })


if hl.plugin.hymission then
    hl.plugin.hymission.gesture({ fingers = 4, direction = "vertical", action = "toggle" })
    hl.plugin.hymission.gesture({
        fingers = 4,
        direction = "horizontal",
        mods = "SUPER + CONTROL",
        action =
        "stage_toggle"
    })
end
