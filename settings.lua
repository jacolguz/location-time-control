-- SPDX-FileCopyrightText: 2026 jacolguz
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Native settings are flat; explicit sort keys and labels express the groups.
local setting_names = { "location", "icon", "factoriopedia", "name", "clock", "controls", "pause" }
local orders = { "a-01", "a-02", "a-03", "a-04", "b-01", "c-01", "c-02" }
for index, name in ipairs(setting_names) do
  data:extend { { type = "bool-setting", name = "ltc-show-" .. name,
    setting_type = "runtime-per-user", default_value = name ~= "factoriopedia", order = orders[index] } }
end
data:extend {
  { type = "string-setting", name = "ltc-max-speed", setting_type = "runtime-global",
    default_value = "16", allowed_values = { "2", "4", "8", "16", "32", "64", "128" }, order = "a" },
  { type = "string-setting", name = "ltc-clock-precision", setting_type = "runtime-per-user",
    default_value = "1", allowed_values = { "dynamic", "1", "5", "10", "15", "20", "30", "60" }, order = "b-02" },
  { type = "bool-setting", name = "ltc-experimental-camera", setting_type = "runtime-per-user",
    default_value = false, order = "d-01" }
}
