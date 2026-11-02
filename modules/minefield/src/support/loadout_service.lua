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

function M.giveStartingItems(session, handle)
  local items = session.config.getStringList("items.starting_items")
  for _, itemString in ipairs(items) do
    local parts = splitColon(itemString)
    if #parts >= 2 then
      local amount = parseInt(parts[2])
      local slotNumber = -1
      if #parts >= 3 then slotNumber = parseInt(parts[3]) end
      if amount ~= nil and slotNumber ~= nil then
        if slotNumber < 0 or slotNumber >= 36 then slotNumber = -1 end
        session.player.giveItem(handle, parts[1], amount, slotNumber)
      end
    end
  end
end

local function applyEffects(session, handle, path)
  local effects = session.config.getStringList(path)
  for _, effectString in ipairs(effects) do
    local parts = splitColon(effectString)
    if #parts >= 3 then
      local duration, amplifier = parseInt(parts[2]), parseInt(parts[3])
      if duration ~= nil and amplifier ~= nil then
        session.player.addPotionEffect(handle, parts[1], duration, amplifier)
      end
    end
  end
end

function M.applyStartingEffects(session, handle)
  applyEffects(session, handle, "effects.starting_effects")
end

function M.applyRespawnEffects(session, handle)
  applyEffects(session, handle, "effects.respawn_effects")
end

return M
