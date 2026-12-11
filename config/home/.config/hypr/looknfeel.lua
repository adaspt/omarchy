-- Change the default Omarchy look'n'feel.

-- Mine, linked by 3-config.sh: smaller gaps than Omarchy's 5 between windows and 10 around them
hl.config({
  general = {
    gaps_in = 3,
    gaps_out = { top = 0, right = 6, bottom = 6, left = 6 },
  },
})

-- Mine: rounded corners, which Omarchy leaves square. Picking sharp or rounded corners
-- in Omarchy's menu (omarchy hyprland corners) overrides this; "theme" keeps it.
hl.config({
  decoration = {
    rounding = 10,
  },
})

-- Mine: the Quake console opens my scratchpad note instead of the coding agent.
-- Omarchy has no setting for it, so this swaps the command its qconsole.lua runs.
local exec_cmd = hl.exec_cmd
hl.exec_cmd = function(cmd, rules)
  if cmd == "omarchy-agent --pick" and rules and rules.workspace == "special:qconsole silent" then
    cmd = 'plain -- "' .. os.getenv("HOME") .. '/OneDrive/Apps/Notes/scratchpad.md"'
  end
  return exec_cmd(cmd, rules)
end

-- Mine: the Quake console covers 2/3 of the screen's height instead of 1/2, at the same width.
-- Omarchy sizes it by the gap left underneath, so this shrinks that gap from 1/2 to 1/3.
local workspace_rule = hl.workspace_rule
hl.workspace_rule = function(rule)
  if rule.workspace == "special:qconsole" and type(rule.gaps_out) == "table" then
    rule.gaps_out.bottom = math.floor(rule.gaps_out.bottom * 2 / 3)
  end
  return workspace_rule(rule)
end
-- Omarchy's qconsole.lua has already set its first gaps by now, and only sets them again when
-- they change. Run it once more for those, without adding its event handlers a second time.
local on = hl.on
hl.on = function() end
pcall(dofile, (os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/qconsole.lua")
hl.on = on

-- Omarchy's examples follow.

-- Opt another application in to Omarchy's standard transparency.
-- Find its class with: hyprctl clients
-- o.transparent_window("my-app")
-- o.transparent_window("my-app", "0.9 0.85") -- Custom active/inactive opacity.

-- https://wiki.hypr.land/Configuring/Basics/Variables/#general
-- hl.config({
--   general = {
--     -- No gaps between windows or borders.
--     gaps_in = 0,
--     gaps_out = 0,
--     border_size = 0,
--
--     -- Change to niri-like side-scrolling layout.
--     layout = "scrolling",
--   },
-- })

-- https://wiki.hypr.land/Configuring/Basics/Variables/#decoration
-- hl.config({
--   decoration = {
--     -- Use round window corners.
--     rounding = 8,
--
--     -- Dim unfocused windows (0.0 = no dim, 1.0 = fully dimmed).
--     dim_inactive = true,
--     dim_strength = 0.15,
--   },
-- })

-- https://wiki.hypr.land/Configuring/Basics/Variables/#animations
-- hl.config({
--   animations = {
--     -- Disable all animations.
--     enabled = false,
--   },
-- })

-- https://wiki.hypr.land/Configuring/Basics/Variables/#layout
-- hl.config({
--   layout = {
--     -- Avoid overly wide single-window layouts on wide screens.
--     single_window_aspect_ratio = { 1, 1 },
--   },
-- })

-- https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/
-- hl.config({
--   scrolling = {
--     -- See only one column per screen instead of two.
--     column_width = 0.97,
--   },
-- })
