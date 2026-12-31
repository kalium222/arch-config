-- decorations

-- cursor
hl.env("HYPRCURSOR_THEME", "rose-pine-hyprcursor")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- decoration
local decoration = {
  rounding = 14,
  rounding_power = 3.0,
  active_opacity = 0.94,
  inactive_opacity = 0.88,
  shadow = {
    enabled = true,
    range = 18,
    render_power = 3,
    color = "rgba(00000055)",
  },
  blur = {
    enabled = true,
    size = 6,
    passes = 2,
    vibrancy = 0.0,
  },
}

hl.config {
  decoration = decoration,
}

-- Emphasize focus without thickening inactive window borders.
hl.window_rule {
  match = { focus = true },
  border_size = 2,
}

-- Blur only the command center overlay using the shared compositor settings.
hl.layer_rule {
  match = { namespace = "^quickshell-center$" },
  blur = true,
}

-- animation

---@class animation
---@field [1] string leaf
---@field [2]? boolean enabled
---@field speed? number speed
---@field curve? string curve
---@field style? string style

---@type animation[]
local animations = {
  { "windowsOut",       style = "popin 80%" },
  { "workspaces",       style = "slidevert" },
  { "specialWorkspace", speed = 5,          curve = "quick", style = "fade" },
}

hl.curve("quick", { type = "bezier", points = { { 0.1, 0 }, { 0.4, 1 } } })

for _, a in ipairs(animations) do
  hl.animation {
    leaf = a[1],
    enabled = a[2] ~= false,
    speed = a.speed or 10,
    bezier = a.curve or "default",
    style = a.style,
  }
end
