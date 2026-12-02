-- SPDX-FileCopyrightText: 2026 jacolguz
-- SPDX-License-Identifier: GPL-3.0-or-later

local inputs = {
  { "pause", "ALT + PAUSE" },
  { "toggle-speed", "SHIFT + KP_MULTIPLY" },
  { "slower", "SHIFT + KP_MINUS" },
  { "faster", "SHIFT + KP_PLUS" },
}
for _, input in ipairs(inputs) do
  data:extend { { type = "custom-input", name = "ltc-" .. input[1], key_sequence = input[2], consuming = "none" } }
end
data:extend { { type = "font", name = "ltc-clock-font", from = "default", size = 22 } }
local styles = data.raw["gui-style"].default
styles["ltc-button"] = {
  type = "button_style",
  parent = "side_menu_button",
  width = 36,
  height = 36,
  padding = 2,
  font = "default-bold",
  default_font_color = { r = 1, g = 1, b = 1 },
  hovered_font_color = { r = 0, g = 0, b = 0 },
  clicked_font_color = { r = 0, g = 0, b = 0 },
}
styles["ltc-sprite-button"] = {
  type = "button_style",
  parent = "side_menu_button",
  width = 36,
  height = 36,
  padding = 3,
  invert_colors_of_picture_when_hovered_or_toggled = false,
}
styles["ltc-speed"] = { type = "button_style", parent = "ltc-button", width = 54 }
styles["ltc-location-icon"] = {
  type = "image_style",
  parent = "image",
  width = 36,
  height = 36,
  stretch_image_to_widget_size = true,
}

styles["ltc-location-button"] = {
  type = "button_style",
  parent = "slot_button",
  width = 36,
  height = 36,
  padding = 0,
}

-- Reuse the editor's native graphics. Invert only the normal-state sprite.
for _, name in ipairs { "pause", "play", "speed_down", "speed_up" } do
  local sprite = table.deepcopy(data.raw["utility-sprites"].default["editor_" .. name])
  sprite.type = "sprite"
  sprite.name = "ltc-editor-" .. name .. "-light"
  sprite.invert_colors = not sprite.invert_colors
  data:extend { sprite }
end

-- Experimental: observe native movement without consuming it.
for _, direction in ipairs { "up", "down", "left", "right" } do
  data:extend { { type = "custom-input", name = "ltc-camera-" .. direction,
    key_sequence = "", linked_game_control = "move-" .. direction, consuming = "none" } }
end
