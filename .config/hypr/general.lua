-- general config

local general = {
  border_size = 1,
  gaps_in = 6,
  gaps_out = 16,
  col = {
    active_border = "rgba(8fbfdcff)",
    inactive_border = "rgba(383e46aa)",
  },
  layout = "scrolling",
  resize_on_border = true,
}

local input = {
  kb_layout = "us",
  kb_options = "caps:swapescape",
  follow_mouse = 2,
  sensitivity = 0,
}

local cursor = {
  no_warps = true,
  enable_hyprcursor = true,
  inactive_timeout = 3,
}

local misc = {
  disable_hyprland_logo = true,
  disable_splash_rendering = true,
  disable_autoreload = true,
  force_default_wallpaper = true,
}

hl.config {
  general = general,
  input = input,
  cursor = cursor,
  misc = misc,
}
