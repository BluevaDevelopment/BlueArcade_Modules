--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local M = {}

local function toInt(text)
  if text == nil then return nil end
  local n = tonumber(text)
  if n == nil or n ~= math.floor(n) then return nil end
  return math.floor(n)
end

local function splitColon(text)
  local parts = {}
  for part in string.gmatch(text, "[^:]+") do
    parts[#parts + 1] = part
  end
  return parts
end

function M.giveStartingItems(session, handle)
  local items = session.config.getStringList("items.starting_items")
  for _, itemString in ipairs(items) do
    local parts = splitColon(itemString)
    if #parts >= 2 then
      local slotNumber = -1
      if #parts >= 3 then slotNumber = toInt(parts[3]) end
      local amount = toInt(parts[2])
      if amount ~= nil and slotNumber ~= nil then
        if slotNumber > 35 then slotNumber = -1 end
        session.player.giveItem(handle, parts[1], amount, slotNumber)
      end
    end
  end
end

local function applyEffects(session, handle, path)
  local effects = session.config.getStringList(path)
  for _, effectString in ipairs(effects) do
    local parts = splitColon(effectString)
    local duration, amplifier = toInt(parts[2]), toInt(parts[3])
    if duration ~= nil and amplifier ~= nil then
      session.player.addPotionEffect(handle, parts[1], duration, amplifier)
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
