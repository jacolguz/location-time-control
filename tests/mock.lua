-- SPDX-FileCopyrightText: 2026 jacolguz
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Run from the mod root with a standard Lua interpreter. This is not a Factorio engine test.
local model = require('scripts.model')
assert(model.clock(0) == '12:00')
assert(model.clock(0.5) == '00:00')
assert(model.clock(0.5 + 1 / 1440) == '00:01')
assert(model.clock(0.5 - 1 / 1440) == '23:59')
assert(model.clock(0.25) == '18:00')
assert(model.step(0.125, -1, 16) == 0.125)
assert(model.step(16, 1, 16) == 16)
assert(model.speed_text(0.125) == '/8')
assert(model.speed_text(128) == 'x128')
local function element(parent, spec)
  local e = { valid = true, visible = spec.visible ~= false, style = {}, tags = spec.tags or {}, enabled = true }
  for k, v in pairs(spec) do if k ~= 'style' then e[k] = v end end
  e.add = function(s) local child = element(e, s); e[s.name] = child; return child end
  e.destroy = function() e.valid = false; parent[spec.name] = nil end
  return e
end
local nauvis = { index = 1, name = 'nauvis', daytime = 0, ticks_per_day = 28800, freeze_daytime = false }
local gleba = { index = 2, name = 'gleba', daytime = 0.5 + 19 / 1440, ticks_per_day = 14400, freeze_daytime = false }
for _, s in ipairs { nauvis, gleba } do s.planet = { name = s.name, prototype = { localised_name = s.name }, surface = s } end
local platform = { index = 3, name = 'platform-1', platform = { name = 'Messenger', space_location = { name = 'gleba', type = 'planet', localised_name = 'Gleba' } } }
local prefs = {}; for _, k in ipairs { 'location', 'icon', 'factoriopedia', 'name', 'clock', 'controls', 'pause' } do prefs['ltc-show-' .. k] = { value = true } end
local top = element({}, { name = 'top' })
local p = { controller_type = 2, index = 1, surface = nauvis, gui = { top = top }, admin = true, print = function() end }
local multiplayer = false
storage = {}; game = { tick = 0, speed = 1, tick_paused = false, ticks_to_run = 0, players = { p }, connected_players = { p }, planets = { gleba = gleba.planet, nauvis = nauvis.planet }, get_player = function() return p end, is_multiplayer = function() return multiplayer end }
settings = { global = { ['ltc-max-speed'] = { value = '16' } }, get_player_settings = function() return prefs end }
local invalid_sprite
helpers = { is_valid_sprite_path = function(sprite) return sprite ~= invalid_sprite end }
local handlers = {}; local init, tick, cmd, load, configuration_changed
local events = setmetatable({}, { __index = function(_, k) return k end })
defines = { events = events, controllers = { remote = 1, character = 2, editor = 3 } }
script = { on_load = function(fn) load = fn end, on_init = function(fn) init = fn end, on_configuration_changed = function(fn) configuration_changed = fn end, on_nth_tick = function(_, fn) tick = fn end, on_event = function(k, fn) if type(k) == 'table' then for _, v in ipairs(k) do handlers[v] = fn end else handlers[k] = fn end end }
commands = { add_command = function(_, _, fn) cmd = fn end }
local opened
p.open_factoriopedia_gui = function(entry) opened = entry end
require('control'); init()
local function click_icon() handlers.on_gui_click({ player_index = 1, element = top.ltc_root.info.content.icon_button }) end
assert(top.ltc_root.info.content.icon_button.visible and not top.ltc_root.info.content.icon.visible)
click_icon(); assert(opened == nauvis.planet.prototype)
local function fire(action) handlers['ltc-' .. action]({ player_index = 1 }) end
assert(top.ltc_root.info.content.clock.caption == '12:00')
assert(top.ltc_root.info.content.icon.sprite == 'space-location/nauvis')
fire('faster'); assert(game.speed == 2)
fire('faster'); assert(game.speed == 4)
fire('toggle-speed'); assert(game.speed == 1)
fire('toggle-speed'); assert(game.speed == 4)
fire('pause'); assert(game.tick_paused and game.speed == 4)
fire('pause'); assert(not game.tick_paused and game.speed == 4)
for i = 1, 10 do fire('slower') end; assert(game.speed == 0.125)
for i = 1, 12 do fire('faster') end; assert(game.speed == 16)
p.surface = platform; tick(); assert(top.ltc_root.info.content.clock.caption == '00:19'); assert(top.ltc_root.info.content.names.primary.caption == 'Messenger'); assert(top.ltc_root.info.content.names.secondary.caption[1] == 'ltc.orbiting'); assert(top.ltc_root.info.content.names.secondary.caption[2] == 'Gleba')
assert(top.ltc_root.info.content.icon.sprite == 'space-location/gleba')
click_icon(); assert(opened == platform.platform.space_location)
platform.platform.space_location = { name = 'modded-planet', type = 'planet', localised_name = 'Modded planet' }; tick()
assert(top.ltc_root.info.content.icon.sprite == 'space-location/modded-planet'); assert(top.ltc_root.info.content.clock.caption == '--:--'); assert(top.ltc_root.info.content.clock.style.font_color.r == 160 / 255); assert(top.ltc_root.info.content.names.secondary.caption[1] == 'ltc.orbiting')
platform.platform.space_location = { name = 'solar-system-edge', type = 'space-location', localised_name = 'Edge' }; tick()
click_icon(); assert(opened == platform.platform.space_location)
assert(top.ltc_root.info.content.icon.sprite == 'space-location/solar-system-edge'); assert(top.ltc_root.info.content.clock.caption == '--:--'); assert(top.ltc_root.info.content.names.secondary.caption == 'Edge')
invalid_sprite = 'space-location/unknown'; platform.platform.space_location = { name = 'unknown', type = 'space-location' }; tick()
assert(not top.ltc_root.info.content.icon_button.visible and top.ltc_root.info.content.icon.visible)
assert(top.ltc_root.info.content.icon.sprite == 'utility/questionmark'); invalid_sprite = nil
platform.platform.space_location = nil; tick(); assert(top.ltc_root.info.content.clock.caption == '--:--')
assert(top.ltc_root.info.content.icon.sprite == 'utility/space_age_icon')
assert(not top.ltc_root.info.content.icon_button.visible and top.ltc_root.info.content.icon.visible)
opened = nil; click_icon(); assert(opened == nil)
local ship = platform.platform
ship.index = 3; ship.completed_trips = 0
ship.space_connection = { name = 'nauvis-gleba', from = { name = 'nauvis', localised_name = 'Nauvis' }, to = { name = 'gleba', localised_name = 'Gleba' } }
ship.distance = 0.2; game.tick = 10; tick()
assert(top.ltc_root.info.content.names.secondary.caption[1] == 'ltc.in-transit')
ship.distance = 0.3; game.tick = 12; tick()
assert(top.ltc_root.info.content.names.secondary.caption[1] == 'ltc.in-transit-to'); assert(top.ltc_root.info.content.names.secondary.caption[2] == 'Gleba')
tick(); assert(top.ltc_root.info.content.names.secondary.caption[2] == 'Gleba')
ship.distance = 0.25; game.tick = 14; tick()
assert(top.ltc_root.info.content.names.secondary.caption[2] == 'Nauvis')
game.tick = 16; tick(); assert(top.ltc_root.info.content.names.secondary.caption[1] == 'ltc.in-transit')
ship.distance = 0.2; game.tick = 18; tick(); assert(top.ltc_root.info.content.names.secondary.caption[2] == 'Nauvis')
ship.completed_trips = 1; ship.distance = 0.9; game.tick = 20; tick(); assert(top.ltc_root.info.content.names.secondary.caption[1] == 'ltc.in-transit')

platform.platform.space_location = { name = 'gleba', type = 'planet', localised_name = 'Gleba' }; tick()
assert(top.ltc_root.info.content.icon.sprite == 'space-location/gleba'); assert(top.ltc_root.info.content.clock.caption == '00:19'); assert(top.ltc_root.info.content.clock.style.font_color.r == 1)
prefs['ltc-show-pause'].value = false; handlers.on_runtime_mod_setting_changed({ setting = 'ltc-show-pause', player_index = 1 }); assert(not top.ltc_root.controls.content.pause)
fire('pause'); assert(top.ltc_root.recovery.visible); cmd({ player_index = 1 }); assert(not game.tick_paused)
multiplayer = true; p.admin = false; fire('slower'); assert(game.speed == 16); fire('pause'); assert(not game.tick_paused)
print('PASS: clock, speed limits, toggle, pause, orbit, transit, visibility, recovery and multiplayer permissions')

click_icon(); assert(opened == platform.platform.space_location) -- non-admin
platform.platform.space_location = { name = 'hidden-stop', type = 'space-location', hidden_in_factoriopedia = true }; tick()
assert(not top.ltc_root.info.content.icon_button.visible)
opened = nil; click_icon(); assert(opened == nil)
p.surface = { name = 'unknown', index = 4, daytime = 0, ticks_per_day = 28800, freeze_daytime = false }; tick(); assert(not top.ltc_root.info.content.icon_button.visible)
assert(top.ltc_root.controls.content.speed.style.font_color.g == 192 / 255)
print('PASS: native encyclopedia access, non-admin access, hidden/transit/unknown fallback and palette')

-- Data-stage style definitions (mock only, not engine rendering).
local original_sprites = {}
for _, name in ipairs { "pause", "play", "speed_down", "speed_up" } do original_sprites["editor_" .. name] = { filename = name .. ".png", width = 32, height = 32, scale = 0.5 } end
local registered = {}
table.deepcopy = function(t) local c = {} for k, v in pairs(t) do c[k] = v end return c end
data = { raw = { ["gui-style"] = { default = {} }, ["utility-sprites"] = { default = original_sprites } }, extend = function(_, list) for _, v in ipairs(list) do registered[v.name] = v end end }
dofile("data.lua")
local styles = data.raw["gui-style"].default
assert(styles["ltc-panel"] == nil and styles["ltc-clock"] == nil)
assert(registered["ltc-clock-font"].size == 22 and registered["ltc-clock-font"].from == "default")
for _, v in ipairs { { "pause", "ALT + PAUSE" }, { "slower", "SHIFT + KP_MINUS" }, { "faster", "SHIFT + KP_PLUS" }, { "toggle-speed", "SHIFT + KP_MULTIPLY" } } do
  assert(registered["ltc-" .. v[1]].key_sequence == v[2])
  assert(registered["ltc-" .. v[1]].consuming == "none")
end
assert(styles["ltc-location-button"].parent == "slot_button")
assert(styles["ltc-button"].parent == "side_menu_button")
assert(styles["ltc-sprite-button"].parent == "side_menu_button")
assert(styles["ltc-speed"].parent == "ltc-button" and styles["ltc-speed"].width == 54)
for _, name in ipairs { "ltc-button", "ltc-sprite-button", "ltc-location-button" } do
  assert(styles[name].width == 36 and styles[name].height == 36)
end
assert(styles["ltc-button"].default_font_color.r == 1)
assert(styles["ltc-button"].hovered_font_color.r == 0)
assert(styles["ltc-button"].clicked_font_color.r == 0)
print("PASS: native style inheritance, dimensions and caption contrast")

assert(styles["ltc-sprite-button"].invert_colors_of_picture_when_hovered_or_toggled == false)
for _, name in ipairs { "pause", "play", "speed_down", "speed_up" } do
  local sprite = registered["ltc-editor-" .. name .. "-light"]
  assert(sprite.type == "sprite" and sprite.invert_colors and sprite.filename == name .. ".png")
  assert(not original_sprites["editor_" .. name].invert_colors)
end
p.surface = nauvis; p.admin = true; multiplayer = false
local function setting(name, value)
  prefs["ltc-show-" .. name].value = value
  handlers.on_runtime_mod_setting_changed({ setting = "ltc-show-" .. name, player_index = 1 })
end
setting("factoriopedia", false)
assert(top.ltc_root.info.content.icon.visible and not top.ltc_root.info.content.icon_button)
assert(top.ltc_root.info.content.icon.sprite == "space-location/nauvis")
opened = nil; click_icon(); assert(opened == nil)
setting("icon", false); setting("icon", true)
assert(not top.ltc_root.info.content.icon_button)
setting("factoriopedia", true); click_icon(); assert(opened == nauvis.planet.prototype)
setting("pause", true)
local function assert_sprite(button, name)
  assert(button.sprite == "ltc-editor-" .. name .. "-light")
  assert(button.hovered_sprite == "utility/editor_" .. name and button.clicked_sprite == button.hovered_sprite)
end
local controls = top.ltc_root.controls.content
assert_sprite(controls.pause, "pause"); assert_sprite(controls.slower, "speed_down"); assert_sprite(controls.faster, "speed_up")
fire("pause"); assert_sprite(controls.pause, "play"); fire("pause"); assert_sprite(controls.pause, "pause")
assert_sprite(top.ltc_root.recovery, "play")
dofile("settings.lua"); assert(registered["ltc-show-factoriopedia"].default_value == false and registered["ltc-show-factoriopedia"].setting_type == "runtime-per-user")
print("PASS: native sprite variants, pause states and optional Factoriopedia")

-- Event-driven location, controls and clock activation.
local clocks = require('scripts.clock')
local model_calls, sync_calls = 0, 0
local original_location, original_sync = model.location, clocks.sync
model.location = function(...) model_calls = model_calls + 1; return original_location(...) end
clocks.sync = function(...) sync_calls = sync_calls + 1; return original_sync(...) end
p.surface = nauvis; handlers.on_player_changed_surface({ player_index = 1 })
assert(handlers.on_tick and clocks.active())
local before_location, before_sync = model_calls, sync_calls
for i = 1, 10 do tick() end
assert(model_calls == before_location and sync_calls == before_sync)
game.speed = 2; tick(); assert(top.ltc_root.controls.content.speed.caption == 'x2')
assert(model_calls == before_location and sync_calls == before_sync)
p.surface = gleba; handlers.on_player_changed_surface({ player_index = 1 }); assert(top.ltc_root.info.content.clock.caption == '00:19')
prefs['ltc-clock-precision'] = { value = '10' }
handlers.on_runtime_mod_setting_changed({ setting = 'ltc-clock-precision', player_index = 1 })
assert(top.ltc_root.info.content.clock.caption == '00:10')
setting('clock', false); assert(not handlers.on_tick and not clocks.active())
setting('clock', true); assert(handlers.on_tick and clocks.active())
p.surface = platform; platform.platform.space_location = nil
handlers.on_player_changed_surface({ player_index = 1 }); assert(not handlers.on_tick and top.ltc_root.info.content.clock.caption == '--:--')
platform.platform.space_location = { name = 'gleba', type = 'planet', localised_name = 'Gleba' }
handlers.on_space_platform_changed_state({ platform = platform.platform }); assert(handlers.on_tick and top.ltc_root.info.content.clock.caption == '00:10')
multiplayer = true; p.admin = false; handlers.on_player_demoted({ player_index = 1 }); assert(not top.ltc_root.controls.content.speed.enabled)
p.admin = true; handlers.on_player_promoted({ player_index = 1 }); assert(top.ltc_root.controls.content.speed.enabled)
-- Simulate a fresh Lua state for a saved game by reloading the control module.
package.loaded['control'] = nil; handlers.on_tick = nil; require('control'); load(); assert(handlers.on_tick)
handlers.on_player_left_game({ player_index = 1 }); assert(not handlers.on_tick and not clocks.active())
handlers.on_player_joined_game({ player_index = 1 }); assert(handlers.on_tick and clocks.active())
assert(registered['ltc-clock-precision'].default_value == '1')
print('PASS: event-driven location, no duplicate clock binding, external speed, precision, conditional dispatch, admin and load/join/leave')


-- Experimental camera input: no movement of character, no simulation advance.
defines.controllers = { remote = 1, character = 2, editor = 3 }
p.valid = true; p.controller_type = defines.controllers.remote; p.position = { x = 10, y = 20 }
local camera_moves = 0
p.teleport = function(pos) p.position = pos; camera_moves = camera_moves + 1; return true end
local function camera(dir, in_gui) handlers['ltc-camera-' .. dir]({ player_index = 1, in_gui = in_gui }) end
for _, dir in ipairs { 'up', 'down', 'left', 'right' } do
  local input = registered['ltc-camera-' .. dir]
  assert(input.linked_game_control == 'move-' .. dir and input.consuming == 'none')
end
game.tick_paused = false; camera('right'); assert(camera_moves == 0)
game.tick_paused = true; game.ticks_to_run = 0; local before_tick = game.tick
p.controller_type = defines.controllers.character; camera('right'); assert(camera_moves == 0)
p.controller_type = defines.controllers.remote; camera('right', true); assert(camera_moves == 0)
p.admin = false; multiplayer = true
assert(registered['ltc-experimental-camera'].default_value == false)
camera('right'); assert(camera_moves == 0)
prefs['ltc-experimental-camera'] = { value = true }
handlers.on_runtime_mod_setting_changed({ setting = 'ltc-experimental-camera', player_index = 1 })
camera('right'); assert(p.position.x == 12 and p.position.y == 20)
camera('up'); assert(p.position.y == 18)
camera('left'); camera('down'); assert(p.position.x == 10 and p.position.y == 20)
assert(camera_moves == 4 and game.tick == before_tick and game.ticks_to_run == 0 and game.tick_paused)
print('PASS: experimental camera input guards, directions, non-admin and zero requested tick advance')

prefs['ltc-experimental-camera'].value = false
handlers.on_runtime_mod_setting_changed({ setting = 'ltc-experimental-camera', player_index = 1 })
camera('right'); assert(camera_moves == 4)
-- Dynamic selection is retained through the normal setting handler and view changes.
prefs['ltc-clock-precision'].value = 'dynamic'
p.surface = nauvis; game.tick_paused = false
handlers.on_runtime_mod_setting_changed({ setting = 'ltc-clock-precision', player_index = 1 })
assert(storage.clocks.surfaces['1:0'].effective_precision == 5)
p.surface = gleba; handlers.on_player_changed_surface({ player_index = 1 })
assert(storage.clocks.surfaces['2:0'].effective_precision == 10)
assert(registered['ltc-clock-precision'].allowed_values[1] == 'dynamic')
print('PASS: camera opt-in and opt-out, dynamic precision setting and surface switch')

-- Localized string choices are converted to numeric runtime values.
assert(registered['ltc-max-speed'].type == 'string-setting')
assert(registered['ltc-max-speed'].default_value == '16')
assert(registered['ltc-clock-precision'].type == 'string-setting')
for _, v in ipairs(registered['ltc-clock-precision'].allowed_values) do
  prefs['ltc-clock-precision'].value = v
  handlers.on_runtime_mod_setting_changed({ setting = 'ltc-clock-precision', player_index = 1 })
  assert(storage.players[1].precision == (v == 'dynamic' and 0 or tonumber(v)))
end
p.admin = true; game.speed = 128
for _, v in ipairs(registered['ltc-max-speed'].allowed_values) do
  settings.global['ltc-max-speed'].value = v; game.speed = 128
  handlers.on_runtime_mod_setting_changed({ setting = 'ltc-max-speed' })
  assert(game.speed == tonumber(v))
  assert(storage.players[1].maximum == tonumber(v))
end
print('PASS: all localized precision and speed choices, numeric conversion and speed clamp')

-- Disabled speed indicator remains informative, without granting permissions.
multiplayer = true; p.admin = false
handlers.on_player_demoted({ player_index = 1 })
for _, v in ipairs { { 0.5, 128 / 255, 192 / 255, 1 }, { 1, 1, 1, 1 }, { 2, 1, 192 / 255, 96 / 255 } } do
  game.speed = v[1]; tick()
  local panel = top.ltc_root.controls.content
  local button = panel.speed
  assert(not button.enabled and not panel.slower.enabled and not panel.faster.enabled)
  for _, key in ipairs { 'font_color', 'disabled_font_color' } do
    local c = button.style[key]; assert(c.r == v[2] and c.g == v[3] and c.b == v[4])
  end
  fire('toggle-speed'); assert(game.speed == v[1])
  p.admin = true; handlers.on_player_promoted({ player_index = 1 }); assert(button.enabled)
  p.admin = false; handlers.on_player_demoted({ player_index = 1 }); assert(not button.enabled)
  assert(button.style.disabled_font_color.r == v[2] and button.style.disabled_font_color.g == v[3] and button.style.disabled_font_color.b == v[4])
end
print('PASS: disabled speed palette, permissions and promotion/demotion for all three colors')

-- Runtime layout and editor shortcut protection (engine-independent).
p.admin = true; multiplayer = false; p.controller_type = defines.controllers.character
handlers.on_player_promoted({ player_index = 1 })
for _, name in ipairs { 'info', 'controls' } do
  local frame = top.ltc_root[name]
  assert(frame.type == 'frame' and frame.style.padding == 4)
  assert(frame.content.type == 'flow' and frame.content.style.padding == 0)
  assert(frame.content.style.horizontal_spacing == 4 and frame.content.style.vertical_align == 'center')
end
local label = top.ltc_root.info.content.clock
assert(label.style.font == 'ltc-clock-font' and label.style.minimal_width == 66 and label.style.horizontal_align == 'center')
print('PASS: native runtime panel layout and clock typography')
settings.global['ltc-max-speed'].value = '16'; game.speed = 2
p.controller_type = defines.controllers.editor
for _, action in ipairs { 'slower', 'faster', 'toggle-speed' } do fire(action); assert(game.speed == 2) end
p.controller_type = defines.controllers.character
fire('faster'); assert(game.speed == 4)
fire('slower'); assert(game.speed == 2)
fire('toggle-speed'); assert(game.speed == 1)
fire('toggle-speed'); assert(game.speed == 2)
print('PASS: default speed inputs use native editor keys without mod actions in editor controller')

-- Foreign or hidden GUI elements must not trigger simulation actions.
local function click(element)
  handlers.on_gui_click({ player_index = 1, element = element })
end
local foreign = element({}, { name = 'foreign', tags = { ltc = 'faster' } })
game.speed = 2
tick()
click(foreign)
assert(game.speed == 2)
local controls = top.ltc_root.controls.content
click(controls.faster)
assert(game.speed == 4)
click(top.ltc_root.recovery)
assert(game.speed == 4 and not game.tick_paused)
local obsolete_button = controls.faster
handlers.on_player_joined_game({ player_index = 1 })
click(obsolete_button)
assert(game.speed == 4)
print('PASS: foreign, hidden and obsolete elements cannot perform mod actions')

-- Reconfiguration rebuilds the interface while retaining the previous speed.
game.speed = 1
storage.previous_speed = 8
p.surface = nauvis
configuration_changed()
assert(storage.previous_speed == 8 and storage.players[1].root == top.ltc_root)
assert(handlers.on_tick and clocks.active())
fire('toggle-speed')
assert(game.speed == 8)
print('PASS: configuration change rebuilds subscriptions and preserves previous speed')
