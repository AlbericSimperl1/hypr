local mainMod = "SUPER"
local launchPrefix = "uwsm app -- "



hl.config({
    plugin = {
        hymission = {
            -- Stage (zijbalk)
            -- stage_enabled = 1,
            -- stage_card_min_width = 120,
            -- stage_card_max_width = 0,
            -- stage_show_empty = 1,
            -- stage_show_active = 0,

            -- Sneller dan de standaardwaarden
            -- hover_relayout_duration = 80, -- standaard 140
            vim_keys = 1,
            -- stage_transition_ms = 150, -- standaard 300
            hide_bar_animation = 0, -- bar verdwijnt direct

            -- Optie A: natuurlijke indeling, vult lege ruimte beter
            layout_engine = "natural",
            natural_scale_flex = 0.25, -- max. toegestaan (standaard 0.22)
            small_window_boost = 1.1, -- kleine vensters worden groter (standaard 1.35)

            -- Minder verloren ruimte
            outer_padding_top = 50,
            outer_padding_right = 50,
            outer_padding_bottom = 50,
            outer_padding_left = 50,
            row_spacing = 26,
            column_spacing = 56,

        },

   },
})

hl.plugin.hyprfocal.indicator({
    anchor = "top",
    size = { x = 4, y = "0%" },
    hide = { delay = 1, duration = 000, style = "slide", reveal_on_mouse = false },
})

hl.plugin.hyprfocal.focus_effect({
    keyboard = "flash",
    mouse = "flash",
    flash = { opacity = 0.92 },
})



