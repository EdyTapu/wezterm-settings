-- ~/.wezterm.lua  -  rose-pine-moon WezTerm with a translucent blurred window
-- and tmux-owned tabs (tmux draws the tab strip; WezTerm's own tab bar stays
-- hidden while a single tab is open).

local wezterm = require("wezterm")

local config = wezterm.config_builder()

local is_windows = os.getenv("OS") and os.getenv("OS"):lower():find("windows")
local is_macos = wezterm.target_triple:lower():find("darwin") ~= nil

config.color_scheme = "rose-pine-moon"
config.max_fps = 120
config.font = wezterm.font("Hack Nerd Font", { weight = "DemiBold" })

-- No OS title bar and no traffic-light buttons.
-- Want the red/yellow/green buttons back? use "INTEGRATED_BUTTONS|RESIZE"
config.window_decorations = "RESIZE"

config.window_frame = {
  font = wezterm.font("Hack Nerd Font", { weight = "Bold" }),
  -- space ABOVE the tab bar so the gold tab is inset from the window top
  border_top_height = "16px",
  border_top_color = "rgba(35,33,54,0.8)",
}

config.inactive_pane_hsb = {
  saturation = 0.0,
  brightness = 0.5,
}

-- Keep the top padding SMALL so tmux's status bar (date/time) sits snug in the
-- top corner right under the tab bar. In a plain shell the gap before the prompt
-- still comes from Starship's blank line (add_newline), so nothing is lost.
-- tmux's status bar is the TOP terminal row, so this padding is what insets
-- the tabs from the window edges: top = space above the tabs, left/right = inset
-- of the tab strip from the sides. (Space BELOW the tabs comes from tmux's blank
-- 2nd status line - see tmux.conf.)
config.window_padding = { left = 16, right = 16, top = 12, bottom = 6 }

-- ── rose-pine palette bits used by the tab bar ──
local BAR_BG = "rgba(35,33,54,0.8)" -- rose-pine base #232136 @ 0.8 == the terminal body
local GOLD = "#ecc07d"
local INK = "#232136"
local MUTED = "#6e6a86"
local SUBTLE = "#908caa"
local TEXT = "#e0def4"

-- ── Retro tab bar: translucent, gold RECTANGLE active tab, no close button ──
config.use_fancy_tab_bar = false
-- Hidden while only the single local tab is open - tmux's own top bar is then
-- the one top row. It reappears automatically if you ever open a second real
-- WezTerm tab (e.g. an SSH domain tab).
config.hide_tab_bar_if_only_one_tab = true
config.show_new_tab_button_in_tab_bar = false
config.tab_max_width = 32

config.colors = {
  tab_bar = {
    background = BAR_BG,
    active_tab = { bg_color = GOLD, fg_color = INK, intensity = "Bold" },
    inactive_tab = { bg_color = BAR_BG, fg_color = MUTED },
    inactive_tab_hover = { bg_color = BAR_BG, fg_color = TEXT },
    new_tab = { bg_color = BAR_BG, fg_color = MUTED },
    new_tab_hover = { bg_color = BAR_BG, fg_color = TEXT },
  },
}

-- gold rectangle with a little padding around "1: zsh"
wezterm.on("format-tab-title", function(tab)
  local title = tab.active_pane.title
  if not title or title == "" then title = "zsh" end
  if #title > 18 then title = title:sub(1, 17) .. "…" end
  return "  " .. (tab.tab_index + 1) .. ": " .. title .. "  "
end)

-- ── tmux owns the tabs; it draws its own top bar (window list top-LEFT, clock +
-- session top-RIGHT - see tmux.conf). So WezTerm doesn't render the window list
-- itself. We just keep a tiny helper to run tmux commands from keybindings.
-- true when the pane's foreground process is a tmux client (local domain).
local function is_tmux(pane)
  if not pane then return false end
  local ok, p = pcall(function() return pane:get_foreground_process_name() end)
  return ok and p ~= nil and p:find("tmux") ~= nil
end

-- Send the tmux PREFIX (C-b = 0x02) followed by `keys` INTO the pane. This routes
-- through the exact tmux client you're looking at, so it always acts on the
-- session you actually see - no `-t <name>` guessing that can hit the wrong
-- (e.g. a leftover grouped) session. On a non-tmux pane (e.g. an SSH tab) it
-- runs the given WezTerm `fallback` action instead, so those tabs still behave.
local function tmux_prefix(win, pane, keys, fallback)
  if is_tmux(pane) then
    win:perform_action(wezterm.action.SendString("\x02" .. keys), pane)
  elseif fallback then
    win:perform_action(fallback, pane)
  end
end

if is_windows then
  config.win32_system_backdrop = "Acrylic"
  config.window_background_opacity = 0.7
end

if is_macos then
  config.window_background_opacity = 0.8
  config.macos_window_background_blur = 50
  config.font_size = 15.0
end

-- ── ONE shared tmux session; tmux owns the tabs ──
-- The local tab attaches to the single session "main" (creating it the first
-- time, -A = attach-or-create). There is exactly ONE local WezTerm tab hosting
-- this tmux client; "tabs" are tmux WINDOWS, drawn by tmux on its own top bar
-- (see tmux.conf). Cmd+T / Cmd+1..9 / Cmd+W are rebound below to tmux
-- new-window / select-window / kill-window, so they never spawn a second local
-- WezTerm tab (which would mirror the session). The session also persists for
-- detach/reattach. (zsh -l loads your PATH, so tmux just needs to be installed.)
if not is_windows then
  config.default_prog = {
    "/bin/zsh", "-lc",
    "exec tmux new-session -A -s main",
  }
end

config.keys = config.keys or {}

-- ── Make the native tab keys drive tmux windows on the local tab ──
-- On the local tmux tab these run tmux (new-window / select-window / kill-window)
-- so "tabs" are tmux windows in the one "main" session. On a non-tmux pane they
-- fall back to the normal WezTerm tab actions.

-- Cmd+T → new tmux window (prefix c) / new WezTerm tab otherwise
table.insert(config.keys, {
  key = "t",
  mods = "CMD",
  action = wezterm.action_callback(function(win, pane)
    tmux_prefix(win, pane, "c", wezterm.action.SpawnTab("CurrentPaneDomain"))
  end),
})

-- Cmd+W → close current tmux window (prefix &; rebound in tmux.conf to
-- kill-window with no y/n prompt) / close the WezTerm tab otherwise
table.insert(config.keys, {
  key = "w",
  mods = "CMD",
  action = wezterm.action_callback(function(win, pane)
    tmux_prefix(win, pane, "&", wezterm.action.CloseCurrentTab({ confirm = true }))
  end),
})

-- Cmd+1..9 → jump to tmux window N (prefix N) / WezTerm tab N otherwise
for i = 1, 9 do
  table.insert(config.keys, {
    key = tostring(i),
    mods = "CMD",
    action = wezterm.action_callback(function(win, pane)
      tmux_prefix(win, pane, tostring(i), wezterm.action.ActivateTab(i - 1))
    end),
  })
end

-- Cmd+Shift+← / → → previous / next tmux window (prefix p / n) / WezTerm tab
table.insert(config.keys, {
  key = "LeftArrow",
  mods = "CMD|SHIFT",
  action = wezterm.action_callback(function(win, pane)
    tmux_prefix(win, pane, "p", wezterm.action.ActivateTabRelative(-1))
  end),
})
table.insert(config.keys, {
  key = "RightArrow",
  mods = "CMD|SHIFT",
  action = wezterm.action_callback(function(win, pane)
    tmux_prefix(win, pane, "n", wezterm.action.ActivateTabRelative(1))
  end),
})

return config
