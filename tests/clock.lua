-- SPDX-FileCopyrightText: 2026 jacolguz
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Standalone deterministic scheduler test; synthetic surfaces, not Factorio.
local model = require('scripts.model')
local clocks = require('scripts.clock')
local function surface(id, period, start)
  return { index = id, ticks_per_day = period, daytime = start or 0, freeze_daytime = false, valid = true }
end
local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
storage = {}; clocks.reset()
local function test_cycle(period, start)
  clocks.reset()
  local a = surface(1, period, start)
  local display = {}; local updates = 0
  local function publish(index, entry) display[index] = entry and entry.caption or '--:--'; updates = updates + 1 end
  publish(1, clocks.sync(1, a, 0)); publish(2, clocks.sync(2, a, 0))
  assert(count(storage.clocks.surfaces) == 1)
  for tick = 1, period * 2 do
    a.daytime = (start + tick / period) % 1
    clocks.tick(tick, publish)
    local expected = model.clock(a.daytime)
    assert(display[1] == expected and display[2] == expected, ('period %d tick %d: %s vs %s'):format(period, tick, display[1], expected))
  end
  clocks.detach(1); assert(count(storage.clocks.surfaces) == 1)
  clocks.detach(2); assert(not next(storage.clocks.surfaces) and not next(storage.clocks.due))
  print('PASS: exact synthetic minute boundaries, shared clock and cleanup, period ' .. period)
end
for _, period in ipairs { 1000, 7200, 10003, 28800, 57600, 120000 } do test_cycle(period, 0.37291) end
clocks.reset()
local a, b = surface(1, 28800, 0), surface(2, 7200, 0.5)
local display = {}; local function publish(i, e) display[i] = e and e.caption or '--:--' end
publish(1, clocks.sync(1, a, 0)); publish(2, clocks.sync(2, a, 0))
publish(1, clocks.sync(1, b, 1)); assert(display[1] == '00:00' and display[2] == '12:00')
assert(count(storage.clocks.surfaces) == 2)
publish(2, clocks.sync(2, nil, 1)); assert(display[2] == '--:--' and count(storage.clocks.surfaces) == 1)
b.freeze_daytime = true; b.daytime = 0.25; publish(1, clocks.sync(1, b, 2)); assert(display[1] == '18:00' and storage.clocks.surfaces[2].frozen)
b.daytime = 0.5; for tick = 3, 62 do clocks.tick(tick, publish) end; assert(display[1] == '00:00')
b.freeze_daytime = false; b.ticks_per_day = 14400; publish(1, clocks.sync(1, b, 63)); assert(storage.clocks.surfaces[2].period == 14400)
b.valid = false; for tick = 64, 123 do clocks.tick(tick, publish) end
assert(display[1] == '--:--' and not next(storage.clocks.surfaces) and not next(storage.clocks.due))
print('PASS: view switches, missing surface, frozen clock, external time change, changed period, deleted surface')

-- Multiple per-player precision settings share entries for equal precision.
for _, period in ipairs { 1000, 7200, 10003, 28800, 57600, 120000 } do
  clocks.reset()
  local a = surface(1, period, 0.37291)
  local display = {}; local precisions = { 1, 10, 15, 30, 10 }
  local function publish(i, e) display[i] = e and e.caption or '--:--' end
  for i, q in ipairs(precisions) do publish(i, clocks.sync(i, a, 0, q)) end
  assert(count(storage.clocks.surfaces) == 4 and clocks.active())
  for tick = 1, period * 2 do
    a.daytime = (0.37291 + tick / period) % 1
    clocks.tick(tick, publish)
    for i, q in ipairs(precisions) do
      local expected = model.format_minute(math.floor(model.minute(a.daytime) / q) * q)
      assert(display[i] == expected, ('precision %d period %d tick %d: %s vs %s'):format(q, period, tick, display[i], expected))
    end
  end
  for i in ipairs(precisions) do clocks.detach(i) end
  assert(not clocks.active() and not next(storage.clocks.due))
  print('PASS: mixed precisions and cleanup, period ' .. period)
end

-- Dynamic groups share one subscription, even if effective precision changes.
for _, case in ipairs { { 60, 30 }, { 1000, 30 }, { 2880, 30 }, { 3456, 30 }, { 3600, 30 }, { 4319, 30 }, { 4320, 20 }, { 5400, 20 }, { 5759, 20 }, { 5760, 15 }, { 7200, 15 }, { 8639, 15 }, { 8640, 10 }, { 10003, 10 }, { 10800, 10 }, { 17279, 10 }, { 17280, 5 }, { 25200, 5 }, { 36000, 5 }, { 72000, 5 } } do
  local period, q = case[1], case[2]
  clocks.reset()
  local a = surface(1, period, 0.37291)
  local display = {}
  local function publish(i, e) display[i] = e and e.caption or '--:--' end
  publish(1, clocks.sync(1, a, 0, 0)); publish(2, clocks.sync(2, a, 0, 0))
  assert(count(storage.clocks.surfaces) == 1 and storage.clocks.surfaces['1:0'].effective_precision == q)
  for tick = 1, period * 2 do
    a.daytime = (0.37291 + tick / period) % 1
    clocks.tick(tick, publish)
    local expected = model.format_minute(math.floor(model.minute(a.daytime) / q) * q)
    assert(display[1] == expected and display[2] == expected, ('dynamic %d period %d tick %d: %s vs %s'):format(q, period, tick, display[1], expected))
  end
  local tick = period * 2
  a.ticks_per_day = 28800; a.freeze_daytime = true; a.daytime = 0.25
  for t = tick + 1, tick + 60 do clocks.tick(t, publish) end
  assert(storage.clocks.surfaces['1:0'].effective_precision == 5 and display[1] == '18:00')
  clocks.detach(1); clocks.detach(2); assert(not clocks.active() and not next(storage.clocks.due))
  print('PASS: dynamic precision, midnight, shared group, external period change and cleanup, period ' .. period)
end

-- Resampling on subscription must also publish to existing players.
clocks.reset()
local shared_surface = surface(1, 28800, 0)
local displays, frozen_states = {}, {}
local function publish_shared(index, entry)
  displays[index] = entry.caption
  frozen_states[index] = entry.frozen
end
local function subscribe(index, tick)
  publish_shared(index, clocks.sync(index, shared_surface, tick, 0, publish_shared))
end
subscribe(1, 0)
shared_surface.daytime = 0.25
shared_surface.freeze_daytime = true
subscribe(2, 1)
assert(displays[1] == '18:00' and displays[2] == '18:00')
assert(frozen_states[1] and frozen_states[2])
for tick = 2, 181 do clocks.tick(tick, publish_shared) end
assert(displays[1] == '18:00' and displays[2] == '18:00')
print('PASS: new subscription publishes changed frozen clock to existing players')

shared_surface.daytime = 0.5 + 19 / 1440
shared_surface.ticks_per_day = 7200
shared_surface.freeze_daytime = false
subscribe(3, 182)
assert(storage.clocks.surfaces['1:0'].effective_precision == 15)
for index = 1, 3 do
  assert(displays[index] == '00:15' and not frozen_states[index])
end
shared_surface.freeze_daytime = true
subscribe(1, 183)
for index = 1, 3 do assert(frozen_states[index]) end
print('PASS: existing subscription, period changes, dynamic precision and freeze transitions')

-- Synthetic load exercises grouping and lifecycle, not engine performance.
clocks.reset()
local large_surface = surface(1, 28800, 0)
local large_display = {}
local function publish_large(index, entry)
  large_display[index] = entry.caption
end
for index = 1, 100 do
  publish_large(index, clocks.sync(index, large_surface, 0, 10, publish_large))
end
assert(count(storage.clocks.surfaces) == 1)
large_surface.daytime = 0.25
for tick = 1, 60 do clocks.tick(tick, publish_large) end
for index = 1, 100 do
  assert(large_display[index] == '18:00')
  clocks.detach(index)
end
assert(not clocks.active() and not next(storage.clocks.due))
print('PASS: 100 synthetic subscribers share one clock and clean up correctly')
