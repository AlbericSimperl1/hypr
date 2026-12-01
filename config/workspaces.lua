-- Workspace rules wiki https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/
-- Add your workspace rules here. Increment the workspace number as you go. Do not have duplicate workspaces.
hl.workspace_rule({ workspace = "name:gaming", monitor = PRIMARY_MONITOR, default = true })
-- hl.workspace_rule({ workspace = "1", monitor = MONITOR1, default = true, persistent = true })
-- hl.workspace_rule({ workspace = "2", monitor = MONITOR1, default = true, persistent = true })
-- hl.workspace_rule({ workspace = "3", monitor = MONITOR1, default = true, persistent = true })
-- hl.workspace_rule({ workspace = "4", monitor = MONITOR2, default = true, persistent = true })
-- hl.workspace_rule({ workspace = "5", monitor = MONITOR2, default = true, persistent = true })
-- hl.workspace_rule({ workspace = "6", monitor = MONITOR2, default = true, persistent = true })
-- Maak workspaces simpel en universeel
-- Elke monitor krijgt zijn eigen persistente workspaces, zelfde indeling als de bar (b2/Ws.qml) en
-- de SUPER+cijfer binds: monitor n (op volgorde van monitor-id) krijgt n*10+1 .. n*10+9.
-- Zonder monitor in de rule zet Hyprland ze bij een reload allemaal op de monitor met focus.
local function bind_workspaces()
    local mons = hl.get_monitors()
    table.sort(mons, function(a, b) return a.id < b.id end)
    for n, m in ipairs(mons) do
        for i = 1, 9 do
            hl.workspace_rule({ workspace = tostring((n - 1) * 10 + i), monitor = m.name, persistent = true, default = i == 1 })
        end
    end
end
bind_workspaces()
hl.on("monitor.added", bind_workspaces)
