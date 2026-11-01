--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local M = {}

local function splitColon(text)
  local parts = {}
  for part in string.gmatch(text .. ":", "([^:]*):") do
    parts[#parts + 1] = part
  end
  while #parts > 0 and parts[#parts] == "" do
    parts[#parts] = nil
  end
  return parts
end

local function parseInt(text)
  if text ~= nil and string.match(text, "^[+-]?%d+$") then return tonumber(text) end
  return nil
end

function M.giveTimedSupplies(session)
  local interval = session.config.getInt("items.timed_supplies.interval_ticks", 0)
  local supplies = session.config.getStringList("items.timed_supplies.items")

  if interval <= 0 or #supplies == 0 then return end

  session.state.supplyTicks = session.state.supplyTicks + 20
  if session.state.supplyTicks % interval ~= 0 then return end

  for _, handle in ipairs(session.players()) do
    if session.isPlaying(handle) then
      for _, itemString in ipairs(supplies) do
        local parts = splitColon(itemString)
        local amount = #parts >= 2 and parseInt(parts[2]) or nil
        if amount ~= nil then
          session.player.giveItem(handle, parts[1], amount, -1)
        end
      end
    end
  end
end

return M
