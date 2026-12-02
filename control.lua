-- SPDX-FileCopyrightText: 2026 jacolguz
-- SPDX-License-Identifier: GPL-3.0-or-later

local model = require("scripts.model")
local clocks = require("scripts.clock")
local ROOT_NAME = "ltc_root"
-- RGB channels normalized explicitly from the agreed 8-bit palette.
local COLOR_NORMAL = { r = 1, g = 1, b = 1 }
local COLOR_DIMMED = { r = 160 / 255, g = 160 / 255, b = 160 / 255 }
local COLOR_SLOW = { r = 128 / 255, g = 192 / 255, b = 1 }
local COLOR_FAST = { r = 1, g = 192 / 255, b = 96 / 255 }
-- Shared helpers and player preferences
-- Explicit sprite states keep the native dark glyph on the yellow hover background.
local function time_sprite(button, name)
  button.sprite = "ltc-editor-" .. name .. "-light"
  button.hovered_sprite = "utility/editor_" .. name
  button.clicked_sprite = "utility/editor_" .. name
end

local function allowed(player)
  return not game.is_multiplayer() or player.admin
end
-- Cache the conversion, but still read the setting to detect external changes.
local maximum_setting, maximum_speed

local function max_speed()
  local value = settings.global["ltc-max-speed"].value
  if maximum_setting ~= value or maximum_speed == nil then
    maximum_setting = value
    maximum_speed = tonumber(value) or 16
  end
  return maximum_speed
end

local function preferences(player)
  local player_settings = settings.get_player_settings(player)
  local prefs = {}
  for _, key in ipairs { "location", "icon", "factoriopedia", "name", "clock", "controls", "pause" } do
    prefs[key] = player_settings["ltc-show-" .. key].value
  end
  local precision = player_settings["ltc-clock-precision"] and player_settings["ltc-clock-precision"].value
  prefs.precision = precision == "dynamic" and 0 or tonumber(precision) or 1
  return prefs
end

local function cache(player)
  storage.players = storage.players or {}
  local player_cache = storage.players[player.index]
  if not player_cache then
    player_cache = {}
    storage.players[player.index] = player_cache
  end
  return player_cache
end

local function simulation_snapshot()
  return { speed = game.speed, paused = game.tick_paused, maximum = max_speed(), multiplayer = game.is_multiplayer() }
end

-- Clock display and conditional event registration
-- Persistent GUI references are rebuilt on configuration changes and player join.
local function update_clock(index, entry)
  local player_cache = storage.players[index]
  local label = player_cache and player_cache.clock_gui
  if not label or not label.valid then
    return
  end
  local caption = entry and entry.caption or "--:--"
  if player_cache.clock ~= caption then
    label.caption = caption
    player_cache.clock = caption
  end
  local frozen = entry and entry.frozen or false
  local unavailable = entry == nil
  if player_cache.frozen ~= frozen or player_cache.unavailable ~= unavailable then
    label.style.font_color = (frozen or unavailable) and COLOR_DIMMED or COLOR_NORMAL
    label.tooltip = frozen and { "ltc.frozen-clock" } or { "ltc.clock-tooltip" }
    player_cache.frozen, player_cache.unavailable = frozen, unavailable
  end
end
local clock_registered = false

local function clock_tick(e)
  if clocks.tick(e.tick, update_clock) and not clocks.active() then
    script.on_event(defines.events.on_tick, nil)
    clock_registered = false
  end
end

local function configure_clock_event()
  local active = clocks.active()
  -- Restore conditional registration from saved state in on_load, without changing storage.
  if active ~= clock_registered then
    script.on_event(defines.events.on_tick, active and clock_tick or nil)
    clock_registered = active
  end
end

-- Location and simulation display updates
local function refresh_location(player, shared, force, sampled_platform, sampled_stop, sampled_name)
  local player_cache = cache(player)
  if not player_cache.info or not player_cache.info.valid then
    return
  end
  local viewed = player.surface
  local result = shared and shared[viewed.index]
  if not result then
    local platform, stop, platform_name
    if sampled_platform then
      platform, stop, platform_name = sampled_platform, sampled_stop, sampled_name
    else
      platform = viewed.platform
      if platform then
        stop, platform_name = platform.space_location, platform.name
      end
    end
    local travel = player_cache
    if platform then
      storage.travel = storage.travel or {}
      travel = storage.travel[viewed.index] or {}
      storage.travel[viewed.index] = travel
    end
    result = { model.location(viewed, travel, platform, stop, platform_name) }
    result.platform, result.stop, result.platform_name = platform, stop, platform_name
    if shared then
      shared[viewed.index] = result
    end
  end
  local sprite, name, subtitle, surface, key = result[1], result[2], result[3], result[4], result[5]
  player_cache.viewed = viewed
  player_cache.platform = result.platform
  player_cache.platform_name = result.platform_name
  player_cache.stop = result.stop
  player_cache.surface_name = result[7]
  if player_cache.location ~= key then
    if player_cache.icon then
      local valid_sprite = helpers.is_valid_sprite_path(sprite)
      local entry = player_cache.icon_button and valid_sprite and result[6]
      entry = entry and not entry.hidden_in_factoriopedia and entry or nil
      player_cache.icon.sprite = valid_sprite and sprite or "utility/questionmark"
      player_cache.icon.visible = not entry
      if player_cache.icon_button then
        player_cache.icon_button.visible = not not entry
        if entry then
          player_cache.icon_button.sprite = sprite
        end
      end
    end
    if player_cache.names then
      player_cache.primary.caption = name
      player_cache.secondary.visible = subtitle ~= nil
      player_cache.secondary.caption = subtitle or ""
    end
    player_cache.location = key
  end
  if player_cache.clock_gui and (force or player_cache.clock_surface ~= surface or not player_cache.clock_bound) then
    player_cache.clock_surface, player_cache.clock_bound = surface, true
    local clock_surface = player.connected ~= false and surface or nil
    local entry = clocks.sync(player.index, clock_surface, game.tick, player_cache.precision, update_clock)
    update_clock(player.index, entry)
    configure_clock_event()
  end
end

local function refresh_controls(player, simulation_state, permissions)
  local player_cache = cache(player)
  if not player_cache.root or not player_cache.root.valid then
    return
  end
  if permissions or player_cache.permitted == nil then
    player_cache.permitted = not simulation_state.multiplayer or player.admin
  end
  local permitted = player_cache.permitted
  local paused, speed, maximum = simulation_state.paused, simulation_state.speed, simulation_state.maximum
  local controls_changed = player_cache.speed ~= speed or player_cache.paused ~= paused
    or player_cache.last_permitted ~= permitted or player_cache.maximum ~= maximum
  if player_cache.panel and controls_changed then
    player_cache.slower.enabled = permitted and speed > model.minimum
    player_cache.faster.enabled = permitted and speed < maximum
    player_cache.speed_gui.enabled = permitted
    player_cache.speed_gui.caption = model.speed_text(speed)
    local speed_color = speed > 1 and COLOR_FAST or speed < 1 and COLOR_SLOW or COLOR_NORMAL
    player_cache.speed_gui.style.font_color = speed_color
    player_cache.speed_gui.style.disabled_font_color = speed_color
    if player_cache.pause then
      player_cache.pause.enabled = permitted
      time_sprite(player_cache.pause, paused and "play" or "pause")
      player_cache.pause.tooltip = paused and { "ltc.resume" } or { "ltc.pause" }
    end
  end
  local recovery = paused and permitted and not player_cache.pause
  if player_cache.recovery_visible ~= recovery then
    player_cache.recovery.visible = recovery
    player_cache.recovery_visible = recovery
  end
  local visible = player_cache.info ~= nil or player_cache.panel ~= nil or (paused and permitted)
  if player_cache.visible ~= visible then
    player_cache.root.visible = visible
    player_cache.visible = visible
  end
  player_cache.speed = speed
  player_cache.paused = paused
  player_cache.last_permitted = permitted
  player_cache.maximum = maximum
end

-- GUI construction
-- Native frame for the border; an explicit flow owns the layout of its contents.
-- Set layout once when rebuilding the GUI, never in the update loop.
local function create_panel(root, name)
  local frame = root.add { type = "frame", name = name, direction = "horizontal", style = "frame" }
  frame.style.padding = 4
  local content = frame.add { type = "flow", name = "content", direction = "horizontal" }
  content.style.padding = 0
  content.style.horizontal_spacing = 4
  content.style.vertical_align = "center"
  return content
end

local function build(player)
  clocks.detach(player.index)
  local top = player.gui.top
  if top[ROOT_NAME] then
    top[ROOT_NAME].destroy()
  end
  storage.players[player.index] = {}
  local prefs = preferences(player)
  local root = top.add { type = "flow", name = ROOT_NAME, direction = "horizontal" }
  root.style.vertical_align = "center"
  root.style.horizontal_spacing = 6
  if (prefs.location and (prefs.icon or prefs.name)) or prefs.clock then
    local info = create_panel(root, "info")
    if prefs.location and prefs.icon then
      info.add { type = "sprite", name = "icon", style = "ltc-location-icon", ignored_by_interaction = true }
      if prefs.factoriopedia then
        info.add {
          type = "sprite-button",
          name = "icon_button",
          style = "ltc-location-button",
          visible = false,
          mouse_button_filter = { "left" },
          tooltip = { "ltc.open-factoriopedia" },
          tags = { ltc = "factoriopedia" },
        }
      end
    end
    if prefs.location and prefs.name then
      local names = info.add { type = "flow", name = "names", direction = "vertical" }
      names.style.vertical_spacing = 0
      names.add { type = "label", name = "primary", style = "bold_label" }
      names.add { type = "label", name = "secondary" }.style.font = "default-small"
    end
    if prefs.clock then
      local clock = info.add { type = "label", name = "clock", style = "label", caption = "--:--" }
      clock.style.font = "ltc-clock-font"
      clock.style.minimal_width = 66
      clock.style.horizontal_align = "center"
    end
  end
  if prefs.controls then
    local panel = create_panel(root, "controls")
    if prefs.pause then
      time_sprite(panel.add {
        type = "sprite-button",
        name = "pause",
        style = "ltc-sprite-button",
        tags = { ltc = "pause" },
      }, "pause")
    end
    time_sprite(panel.add {
      type = "sprite-button",
      name = "slower",
      style = "ltc-sprite-button",
      tooltip = { "ltc.slower" },
      tags = { ltc = "slower" },
    }, "speed_down")
    time_sprite(panel.add {
      type = "sprite-button",
      name = "faster",
      style = "ltc-sprite-button",
      tooltip = { "ltc.faster" },
      tags = { ltc = "faster" },
    }, "speed_up")
    panel.add {
      type = "button",
      name = "speed",
      caption = "x1",
      style = "ltc-speed",
      tooltip = { "ltc.toggle-speed" },
      tags = { ltc = "toggle-speed" },
    }
  end
  time_sprite(root.add {
    type = "sprite-button",
    name = "recovery",
    style = "ltc-sprite-button",
    tooltip = { "ltc.resume" },
    visible = false,
    tags = { ltc = "resume" },
  }, "play")
  local player_cache = cache(player)
  local camera_setting = settings.get_player_settings(player)["ltc-experimental-camera"]
  player_cache.camera_enabled = camera_setting and camera_setting.value or false
  player_cache.root = root
  player_cache.info = root.info and root.info.content
  player_cache.panel = root.controls and root.controls.content
  player_cache.recovery = root.recovery
  player_cache.precision = prefs.precision
  if player_cache.info then
    player_cache.icon = player_cache.info.icon
    player_cache.icon_button = player_cache.info.icon_button
    player_cache.names = player_cache.info.names
    player_cache.clock_gui = player_cache.info.clock
    if player_cache.names then
      player_cache.primary, player_cache.secondary = player_cache.names.primary, player_cache.names.secondary
    end
  end
  if player_cache.panel then
    player_cache.pause = player_cache.panel.pause
    player_cache.slower = player_cache.panel.slower
    player_cache.faster = player_cache.panel.faster
    player_cache.speed_gui = player_cache.panel.speed
  end
  refresh_location(player, nil, true)
  refresh_controls(player, simulation_snapshot(), true)
  configure_clock_event()
end

-- Simulation state and periodic fallback
local function refresh_all()
  local simulation_state = simulation_snapshot()
  for _, player in pairs(game.connected_players) do
    refresh_controls(player, simulation_state, true)
  end
  storage.last_global = simulation_state
end
-- Poll inexpensive state for external changes and missed location events.
-- Allocate per-pass caches only when there is actual work to share.
local function general_tick()
  local previous_state = storage.last_global
  local speed, paused, maximum, multiplayer = game.speed, game.tick_paused, max_speed(), game.is_multiplayer()
  local changed = not previous_state or previous_state.speed ~= speed or previous_state.paused ~= paused
    or previous_state.maximum ~= maximum or previous_state.multiplayer ~= multiplayer
  local simulation_state = changed and { speed = speed, paused = paused, maximum = maximum, multiplayer = multiplayer }
    or previous_state
  local shared, observed
  for _, player in pairs(game.connected_players) do
    local player_cache = storage.players[player.index]
    if player_cache then
      if changed then
        refresh_controls(player, simulation_state, previous_state and previous_state.multiplayer ~= multiplayer)
      end
      if player_cache.info then
        local viewed = player.surface
        local refresh = viewed ~= player_cache.viewed
        local sampled_platform, sampled_stop, sampled_name
        if not refresh and player_cache.platform then
          local platform = player_cache.platform
          if platform.valid == false then
            refresh = true
          else
            local stop, platform_name = platform.space_location, platform.name
            refresh = (not player_cache.stop and player_cache.names) or stop ~= player_cache.stop
              or platform_name ~= player_cache.platform_name
            if refresh then
              sampled_platform, sampled_stop, sampled_name = platform, stop, platform_name
            end
          end
        elseif not refresh and player_cache.surface_name then
          refresh = viewed.name ~= player_cache.surface_name
        end
        if refresh then
          shared = shared or {}
          refresh_location(player, shared, false, sampled_platform, sampled_stop, sampled_name)
        end
        if player_cache.platform then
          observed = observed or {}
          observed[viewed.index] = true
        end
      end
    end
  end
  if storage.travel then
    for id in pairs(storage.travel) do
      if not observed or not observed[id] then
        storage.travel[id] = nil
      end
    end
  end
  if changed then
    storage.last_global = simulation_state
  end
end

-- Simulation actions
local function perform(player, action)
  if not allowed(player) then
    player.print({ "ltc.admin-only" })
    return
  end
  local speed = game.speed
  if action == "pause" or action == "resume" then
    game.tick_paused = action == "pause" and not game.tick_paused or false
    if game.tick_paused then
      game.ticks_to_run = 0
    end
  elseif action == "slower" or action == "faster" then
    local next_speed = model.step(speed, action == "faster" and 1 or -1, max_speed())
    if speed ~= 1 then
      storage.previous_speed = speed
    end
    game.speed = next_speed
    if next_speed ~= 1 then
      storage.previous_speed = next_speed
    end
  elseif action == "toggle-speed" then
    if speed == 1 then
      game.speed = math.max(model.minimum, math.min(max_speed(), storage.previous_speed or 2))
    else
      storage.previous_speed = speed
      game.speed = 1
    end
  else
    return
  end
  refresh_all()
end

-- Lifecycle and event registration
local function initialize()
  storage.players = {}
  clocks.reset()
  storage.travel = {}
  storage.last_global = nil
  storage.previous_speed = storage.previous_speed or 2
  for _, player in pairs(game.players) do
    build(player)
  end
  configure_clock_event()
end
script.on_init(initialize)
script.on_configuration_changed(initialize)
if script.on_load then
  script.on_load(configure_clock_event)
end
script.on_event({ defines.events.on_player_created, defines.events.on_player_joined_game }, function(e)
  local player = game.get_player(e.player_index)
  if player then
    build(player)
  end
end)
script.on_event({ defines.events.on_player_changed_surface, defines.events.on_player_controller_changed }, function(e)
  local player = game.get_player(e.player_index)
  if player then
    refresh_location(player, nil, true)
  end
end)
if defines.events.on_space_platform_changed_state then
  script.on_event(defines.events.on_space_platform_changed_state, function(e)
    local shared
    for _, player in pairs(game.connected_players) do
      local player_cache = storage.players[player.index]
      if player_cache and player_cache.platform == e.platform then
        shared = shared or {}
        refresh_location(player, shared, true)
      end
    end
  end)
end

local function surface_changed()
  local shared = {}
  for _, player in pairs(game.connected_players) do
    refresh_location(player, shared, true)
  end
end
for _, name in ipairs { "on_surface_created", "on_surface_deleted", "on_surface_renamed" } do
  if defines.events[name] then
    script.on_event(defines.events[name], surface_changed)
  end
end
script.on_event(defines.events.on_player_removed, function(e)
  clocks.detach(e.player_index)
  storage.players[e.player_index] = nil
  configure_clock_event()
end)
script.on_event(defines.events.on_player_left_game, function(e)
  clocks.detach(e.player_index)
  configure_clock_event()
end)
script.on_event({ defines.events.on_player_promoted, defines.events.on_player_demoted }, function(e)
  local player = game.get_player(e.player_index)
  if player then
    refresh_controls(player, simulation_snapshot(), true)
  end
end)
script.on_event(defines.events.on_runtime_mod_setting_changed, function(e)
  if e.setting == "ltc-max-speed" then
    local maximum = max_speed()
    if game.speed > maximum then
      game.speed = maximum
    end
    refresh_all()
  elseif e.setting == "ltc-experimental-camera" and e.player_index then
    local player = game.get_player(e.player_index)
    if player then
      cache(player).camera_enabled = settings.get_player_settings(player)[e.setting].value
    end
  elseif (e.setting:sub(1, 9) == "ltc-show-" or e.setting == "ltc-clock-precision") and e.player_index then
    local player = game.get_player(e.player_index)
    if player then
      build(player)
    end
  end
end)
-- Poll every six simulation ticks to balance responsiveness and overhead.
script.on_nth_tick(6, general_tick)

-- GUI actions and keyboard shortcuts
script.on_event(defines.events.on_gui_click, function(e)
  if not e.element or not e.element.valid then
    return
  end
  local tags = e.element.tags
  local action = tags and tags.ltc
  if action then
    local player = game.get_player(e.player_index)
    if not player then
      return
    end
    if action == "factoriopedia" then
      local player_cache = storage.players[player.index]
      if not player_cache or e.element ~= player_cache.icon_button or not e.element.visible then
        return
      end
      -- Resolve the current viewed location on click; never use a stale cached target.
      local entry = model.factoriopedia_entry(player.surface)
      if entry then
        player.open_factoriopedia_gui(entry)
      end
    else
      local player_cache = storage.players[player.index]
      if not player_cache then
        return
      end
      local expected
      if action == "pause" then
        expected = player_cache.pause
      elseif action == "resume" then
        expected = player_cache.recovery
      elseif action == "slower" then
        expected = player_cache.slower
      elseif action == "faster" then
        expected = player_cache.faster
      elseif action == "toggle-speed" then
        expected = player_cache.speed_gui
      end
      if expected ~= e.element or not e.element.visible or not e.element.enabled then
        return
      end
      perform(player, action)
    end
  end
end)
for _, action in ipairs { "pause", "toggle-speed", "slower", "faster" } do
  script.on_event("ltc-" .. action, function(e)
    local player = game.get_player(e.player_index)
    if not player then
      return
    end
    -- The editor already owns the same three default speed keys.
    if action ~= "pause" and player.controller_type == defines.controllers.editor then
      return
    end
    perform(player, action)
  end)
end
commands.add_command("ltc-resume", { "ltc.recovery-command" }, function(e)
  local player = e.player_index and game.get_player(e.player_index)
  if player then
    perform(player, "resume")
  else
    game.tick_paused = false
    refresh_all()
  end
end)

-- Experimental remote camera movement does not request simulation ticks.
local camera_offsets = { up = { 0, -2 }, down = { 0, 2 }, left = { -2, 0 }, right = { 2, 0 } }
for direction, offset in pairs(camera_offsets) do
  script.on_event("ltc-camera-" .. direction, function(e)
    if not game.tick_paused or e.in_gui then
      return
    end
    local player_cache = storage.players[e.player_index]
    if not player_cache or not player_cache.camera_enabled then
      return
    end
    local player = game.get_player(e.player_index)
    if not player or not player.valid or player.controller_type ~= defines.controllers.remote then
      return
    end
    local pos = player.position
    player.teleport({ x = pos.x + offset[1], y = pos.y + offset[2] })
  end)
end
