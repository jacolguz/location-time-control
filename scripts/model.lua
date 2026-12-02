-- SPDX-FileCopyrightText: 2026 jacolguz
-- SPDX-License-Identifier: GPL-3.0-or-later

local M = {}
M.minimum = 0.125

function M.minute(daytime)
  return math.floor(((daytime + 0.5) % 1) * 1440 + 1e-8) % 1440
end

function M.format_minute(minute)
  return string.format("%02d:%02d", math.floor(minute / 60), minute % 60)
end

function M.clock(daytime)
  return M.format_minute(M.minute(daytime))
end

function M.speed_text(speed)
  if speed < 1 and math.abs(1 / speed - math.floor(1 / speed + 0.5)) < 0.0001 then
    return "/" .. string.format("%.0f", 1 / speed)
  end
  return "x" .. string.format("%.4g", speed)
end

function M.step(speed, direction, maximum)
  return math.max(M.minimum, math.min(maximum, speed * (direction > 0 and 2 or 0.5)))
end
-- The API documents distance=0 at connection.from and distance=1 at connection.to.
-- Observe movement rather than assuming the prototype or schedule direction.
-- Only the viewed platform is sampled; no schedule or platform scans.
function M.travel_destination(platform, cache, tick)
  local connection = platform.space_connection
  local distance = platform.distance
  if not connection or distance == nil then
    cache.travel = nil
    return nil
  end
  local last_stop = platform.last_visited_space_location
  local last_stop_name = last_stop and last_stop.name
  local completed_trips = platform.completed_trips
  local platform_index = platform.index
  local connection_name = connection.name
  local previous = cache.travel
  local direction
  if previous and previous.connection == connection_name and previous.platform == platform_index
      and previous.last_stop == last_stop_name
      and previous.trips == completed_trips then
    if distance > previous.distance then
      direction = 1
    elseif distance < previous.distance then
      direction = -1
    elseif tick == previous.tick then
      direction = previous.direction
    end
  end
  if not previous then
    previous = {}
    cache.travel = previous
  end
  previous.connection = connection_name
  previous.platform = platform_index
  previous.last_stop = last_stop_name
  previous.trips = completed_trips
  previous.distance, previous.tick, previous.direction = distance, tick, direction
  if direction == 1 then
    return connection.to
  end
  if direction == -1 then
    return connection.from
  end
  return nil
end

function M.location(surface, cache, platform, stop, platform_name)
  if platform then
    local stop_name = stop and stop.name
    local is_planet = stop and stop.type == "planet"
    local planet = is_planet and game.planets[stop_name] or nil
    local target = planet and planet.surface or nil
    local sprite = stop and "space-location/" .. stop_name or "utility/space_age_icon"
    local subtitle, location_key
    if stop then
      cache.travel = nil
      local stop_label = stop.localised_name
      subtitle = is_planet and { "ltc.orbiting", stop_label } or stop_label
      location_key = "stop:" .. stop_name
    else
      local destination = M.travel_destination(platform, cache, game.tick)
      subtitle = destination and { "ltc.in-transit-to", destination.localised_name } or { "ltc.in-transit" }
      location_key = "travel:" .. (destination and destination.name or "unknown")
    end
    return sprite, platform_name, subtitle, target,
      "platform:" .. surface.index .. ":" .. platform_name .. ":" .. location_key, stop
  end
  cache.travel = nil
  local planet = surface.planet
  if planet then
    local prototype = planet.prototype
    return "space-location/" .. planet.name, prototype.localised_name, nil, surface,
      "planet:" .. surface.index, prototype
  end
  local surface_name = surface.name
  return "utility/questionmark", surface_name, nil, surface,
    "surface:" .. surface.index .. ":" .. surface_name, nil, surface_name
end
-- A space-location prototype is a native FactoriopediaID.
function M.factoriopedia_entry(surface)
  local entry
  local platform = surface.platform
  if platform then
    entry = platform.space_location
  else
    local planet = surface.planet
    entry = planet and planet.prototype
  end
  if entry and not entry.hidden_in_factoriopedia then
    return entry
  end
  return nil
end
return M
