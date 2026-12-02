-- SPDX-FileCopyrightText: 2026 jacolguz
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Shared, deterministic clock scheduler. All persistent state lives in storage.
local model = require('scripts.model')
local M = {}
local MAX_WAIT = 60 -- bound detection of external daytime changes in simulation ticks

local function state()
  storage.clocks = storage.clocks or { surfaces = {}, due = {}, players = {} }
  return storage.clocks
end

local function unschedule(scheduler, entry)
  if not entry.due then
    return
  end
  local bucket = scheduler.due[entry.due]
  if bucket then
    bucket[entry.id] = nil
    if not next(bucket) then
      scheduler.due[entry.due] = nil
    end
  end
  entry.due = nil
end

local function schedule(scheduler, entry, tick, delay)
  unschedule(scheduler, entry)
  local due = tick + delay
  scheduler.due[due] = scheduler.due[due] or {}
  scheduler.due[due][entry.id] = true
  entry.due = due
end

local function sample(scheduler, entry, tick, snapshots)
  local surface = entry.surface
  local daytime, frozen, period
  if snapshots then
    local snapshot = snapshots[surface.index]
    if not snapshot then
      snapshot = { daytime = surface.daytime, frozen = surface.freeze_daytime, period = surface.ticks_per_day }
      snapshots[surface.index] = snapshot
    end
    daytime, frozen, period = snapshot.daytime, snapshot.frozen, snapshot.period
  else
    daytime, frozen, period = surface.daytime, surface.freeze_daytime, surface.ticks_per_day
  end
  -- Keep the selected mode in the subscription key; dynamic groups can change
  -- effective precision without rebinding any players or querying the API again.
  local precision = entry.precision or 1
  if precision == 0 then
    if entry.period ~= period or not entry.effective_precision then
      local target = period and period > 0 and 86400 / period or 5
      entry.effective_precision = target <= 5 and 5 or target <= 10 and 10
        or target <= 15 and 15 or target <= 20 and 20 or 30
    end
    precision = entry.effective_precision
  end
  local minute = math.floor(model.minute(daytime) / precision) * precision
  if entry.minute ~= minute then
    entry.minute = minute
    entry.caption = model.format_minute(minute)
  end
  entry.frozen = frozen
  entry.period = period
  -- Wake at the next minute boundary, or sooner for a safety resync.
  local delay = MAX_WAIT
  if not entry.frozen and entry.period and entry.period > 0 then
    local phase = ((daytime + 0.5) % 1) * 1440 + 1e-8
    local minutes_until_boundary = math.min(precision - phase % precision, 1440 - phase)
    local ticks_until_boundary = math.ceil(minutes_until_boundary * entry.period / 1440 - 1e-8)
    delay = math.max(1, math.min(MAX_WAIT, ticks_until_boundary))
  end
  schedule(scheduler, entry, tick, delay)
end

function M.reset()
  storage.clocks = { surfaces = {}, due = {}, players = {} }
end

function M.detach(index)
  local scheduler = state()
  local id = scheduler.players[index]
  if not id then
    return
  end
  scheduler.players[index] = nil
  local entry = scheduler.surfaces[id]
  if not entry then
    return
  end
  entry.players[index] = nil
  if not next(entry.players) then
    unschedule(scheduler, entry)
    scheduler.surfaces[id] = nil
  end
end

function M.active()
  return storage.clocks ~= nil and next(storage.clocks.surfaces) ~= nil
end

function M.sync(index, surface, tick, precision, update)
  local scheduler = state()
  if not surface or surface.valid == false then
    M.detach(index)
    return nil
  end
  precision = precision or 1
  local id = precision == 1 and surface.index or (surface.index .. ":" .. precision)
  if scheduler.players[index] ~= id then
    M.detach(index)
  end
  local entry = scheduler.surfaces[id]
  if not entry then
    entry = { id = id, surface = surface, precision = precision, players = {} }
    scheduler.surfaces[id] = entry
    sample(scheduler, entry, tick)
  elseif entry.surface.valid == false or entry.surface ~= surface
      or entry.frozen ~= surface.freeze_daytime or entry.period ~= surface.ticks_per_day then
    local old_minute, old_frozen = entry.minute, entry.frozen
    entry.surface = surface
    sample(scheduler, entry, tick)
    -- A subscription can resample an existing group before its scheduled tick.
    -- Publish changed state to existing subscribers before returning to the caller.
    if update and (old_minute ~= entry.minute or old_frozen ~= entry.frozen) then
      for subscriber in pairs(entry.players) do
        if subscriber ~= index then
          update(subscriber, entry)
        end
      end
    end
  end
  entry.players[index] = true
  scheduler.players[index] = id
  return entry
end

function M.tick(tick, update)
  local scheduler = storage.clocks
  local bucket = scheduler and scheduler.due[tick]
  if not bucket then
    return false
  end
  scheduler.due[tick] = nil
  local first = next(bucket)
  local snapshots = first and next(bucket, first) and {} or nil
  for id in pairs(bucket) do
    local entry = scheduler.surfaces[id]
    if entry and entry.due == tick then
      entry.due = nil
      if entry.surface.valid == false then
        for index in pairs(entry.players) do
          scheduler.players[index] = nil
          update(index, nil)
        end
        scheduler.surfaces[id] = nil
      else
        local old_minute, old_frozen = entry.minute, entry.frozen
        sample(scheduler, entry, tick, snapshots)
        if old_minute ~= entry.minute or old_frozen ~= entry.frozen then
          for index in pairs(entry.players) do
            update(index, entry)
          end
        end
      end
    end
  end
  return true
end
return M
