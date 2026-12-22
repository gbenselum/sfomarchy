-- sfomarchy "touch" workspace layout for Hyprland 0.57+ (Omarchy Lua runtime).
--
-- Registers a per-workspace `touch` mode directly inside Hyprland's Lua event loop:
--   - Any window opening or moving onto a `touch` workspace is tiled (if floating),
--     tagged `omarchy-touch-workspace`, focused, and maximized (`fullscreen mode="maximized"`)
--     with 0ms latency — no external polling and no double-tap-to-fullscreen bug.
--   - Moving a window out of a `touch` workspace (or disabling `touch` on that workspace)
--     cleanly unmaximizes it and removes the tag.
--   - Per-workspace state persists in ~/.local/state/omarchy/sfomarchy-touch-workspaces.txt
--     (one workspace ID per line) so Hyprland reloads restore your touch workspaces.

local TOUCH_TAG = "omarchy-touch-workspace"
local STATE_HOME = os.getenv("XDG_STATE_HOME") or ((os.getenv("HOME") or "") .. "/.local/state")
local STATE_FILE = STATE_HOME .. "/omarchy/sfomarchy-touch-workspaces.txt"

_G.sfomarchy = _G.sfomarchy or {}

local touch_workspaces = {}
local watching = false

local function is_touch_workspace(id)
  id = tonumber(id)
  if not id or id < 1 then
    return false
  end
  return touch_workspaces[tostring(id)] == true
end

local function load_state()
  touch_workspaces = {}
  local f = io.open(STATE_FILE, "r")
  if not f then
    return
  end
  for line in f:lines() do
    local ws = line:match("^%s*(%d+)%s*$")
    if ws then
      touch_workspaces[ws] = true
    end
  end
  f:close()
end

local function save_state()
  os.execute('mkdir -p "' .. STATE_HOME .. '/omarchy"')
  local f = io.open(STATE_FILE, "w")
  if not f then
    return
  end
  local keys = {}
  for ws, active in pairs(touch_workspaces) do
    if active then
      table.insert(keys, tonumber(ws))
    end
  end
  table.sort(keys)
  for _, ws in ipairs(keys) do
    f:write(tostring(ws) .. "\n")
  end
  f:close()
end

local function unmaximize_others(ws_id, keep_address)
  local ok, wins = pcall(hl.get_workspace_windows, tostring(ws_id))
  if not ok or not wins then
    return
  end
  for _, other in ipairs(wins) do
    if other.address ~= keep_address and (other.fullscreen or 0) == 1 then
      pcall(function()
        hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "unset", window = other }))
      end)
    end
  end
end

local function apply_touch_to_window(window, ws_id)
  if not window or not window.address then
    return
  end
  unmaximize_others(ws_id, window.address)
  pcall(function()
    if window.floating then
      hl.dispatch(hl.dsp.window.float({ action = "off", window = window }))
    end
    hl.dispatch(hl.dsp.window.tag({ tag = "+" .. TOUCH_TAG, window = window }))
    hl.dispatch(hl.dsp.focus({ window = window }))
    hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "set", window = window }))
  end)
end

local function release_touch_from_window(window)
  if not window or not window.address then
    return
  end
  pcall(function()
    hl.dispatch(hl.dsp.window.tag({ tag = "-" .. TOUCH_TAG, window = window }))
    if (window.fullscreen or 0) == 1 then
      hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "unset", window = window }))
    end
  end)
end

local function arrange_workspace(ws_id)
  local ok, wins = pcall(hl.get_workspace_windows, tostring(ws_id))
  if not ok or not wins then
    return
  end
  if is_touch_workspace(ws_id) then
    -- Tile & tag all windows on this touch workspace, then maximize the most recently focused one
    local target = nil
    for _, w in ipairs(wins) do
      pcall(function()
        if w.floating then
          hl.dispatch(hl.dsp.window.float({ action = "off", window = w }))
        end
        hl.dispatch(hl.dsp.window.tag({ tag = "+" .. TOUCH_TAG, window = w }))
      end)
      if not target or (w.focusHistoryID or 999) < (target.focusHistoryID or 999) then
        target = w
      end
    end
    if target then
      apply_touch_to_window(target, ws_id)
    end
  else
    for _, w in ipairs(wins) do
      release_touch_from_window(w)
    end
  end
end

local function ensure_watch()
  if watching then
    return
  end
  watching = true

  -- Fires natively inside Hyprland the instant ANY new app window opens
  hl.on("window.open", function(window)
    local id = window and window.workspace and window.workspace.id
    if not is_touch_workspace(id) then
      return
    end
    -- Small 1ms defer lets Omarchy's workspace-modes.lua finish first so touch wins cleanly
    hl.timer(function()
      apply_touch_to_window(window, id)
    end, { type = "oneshot", timeout = 1 })
  end)

  -- Fires when a window is moved into or out of a touch workspace
  hl.on("window.move_to_workspace", function(window, workspace)
    local id = tonumber(workspace and workspace.id or (window and window.workspace and window.workspace.id))
    hl.timer(function()
      if is_touch_workspace(id) then
        apply_touch_to_window(window, id)
      else
        release_touch_from_window(window)
      end
    end, { type = "oneshot", timeout = 1 })
  end)
end

-- Public Lua API callable via `hyprctl eval 'sfomarchy.set_touch_workspace("1", true)'`
function _G.sfomarchy.set_touch_workspace(ws, enabled)
  ensure_watch()
  local ws_str = tostring(ws)
  if not ws_str:match("^%d+$") then
    return
  end
  if enabled then
    touch_workspaces[ws_str] = true
    pcall(function()
      hl.workspace_rule({ workspace = ws_str, layout = "dwindle", gaps_in = 0, gaps_out = 0 })
    end)
  else
    touch_workspaces[ws_str] = nil
  end
  save_state()
  arrange_workspace(ws_str)
end

function _G.sfomarchy.is_touch_workspace(ws)
  return is_touch_workspace(ws)
end

-- Restore saved touch workspaces on Hyprland startup/reload
load_state()
ensure_watch()
for ws, active in pairs(touch_workspaces) do
  if active then
    pcall(function()
      hl.workspace_rule({ workspace = ws, layout = "dwindle", gaps_in = 0, gaps_out = 0 })
    end)
  end
end

-- Override Omarchy's 3-mode layout cycle bindings to include "touch" as the 4th mode:
-- dwindle (󱓻) -> floating (󰔶) -> scrolling (󰝥) -> touch (󰔴)
local TOGGLE_BIN = (os.getenv("HOME") or "") .. "/.local/bin/sfomarchy-layout-toggle"
if o and o.bind then
  pcall(function()
    o.bind("SUPER + L", "Cycle workspace layout (4 modes)", TOGGLE_BIN .. " cycle next")
    o.bind("SUPER + ALT + L", "Cycle workspace layout back (4 modes)", TOGGLE_BIN .. " cycle back")
    o.bind("XF86Display", "Cycle workspace layout (4 modes)", TOGGLE_BIN .. " cycle next")
  end)
end
