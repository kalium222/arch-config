-- monitor related

---@class monitor
---@field [1] string name
---@field [2] string mode
---@field position? string position
---@field scale? number scale

---@type monitor[]
local monitors = {}

for _, monitor in ipairs(monitors) do
  hl.monitor {
    output = monitor[1],
    mode = monitor[2] or "preferred",
    position = monitor.position or "auto",
    scale = monitor.scale or "auto",
  }
end
