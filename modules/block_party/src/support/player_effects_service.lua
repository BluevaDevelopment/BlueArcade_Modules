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
  for part in string.gmatch(text, "[^:]+") do
    parts[#parts + 1] = part
  end
  return parts
end

function M.giveStartingItems(session, handle)
  local items = session.config.getStringList("items.starting_items")
  for _, itemString in ipairs(items) do
    local parts = splitColon(itemString)
    local amount = tonumber(parts[2])
    local slotNumber = -1
    if #parts >= 3 then slotNumber = tonumber(parts[3]) end
    if #parts >= 2 and amount ~= nil and slotNumber ~= nil then
      if slotNumber < 0 or slotNumber >= 36 then slotNumber = -1 end
      session.player.giveItem(handle, parts[1], amount, slotNumber)
    end
  end
end

local function applyEffects(session, handle, path)
  local effects = session.config.getStringList(path)
  for _, effectString in ipairs(effects) do
    local parts = splitColon(effectString)
    if #parts >= 3 and tonumber(parts[2]) ~= nil and tonumber(parts[3]) ~= nil then
      session.player.addPotionEffect(handle, parts[1], tonumber(parts[2]), tonumber(parts[3]))
    end
  end
end

function M.applyStartingEffects(session, handle)
  applyEffects(session, handle, "effects.starting_effects")
end

function M.giveTargetItem(session, handle, targetMaterial)
  if not session.config.getBoolean("gameplay.give_target_item", true) then return end
  if targetMaterial == nil or targetMaterial == "AIR" then return end

  local slot = session.config.getInt("gameplay.target_item_slot", 4)
  local name = session.config.translation(handle, "items.target_name")
  if slot >= 36 and slot <= 40 then
    local kept = session.player.snapshotSlot(handle, 0)
    session.player.giveEnchantedItem(handle, targetMaterial, 1, 0, nil, nil, false, name, {})
    local token = session.player.snapshotSlot(handle, 0)
    session.player.restoreSlot(handle, 0, kept)
    session.player.restoreSlot(handle, slot, token)
    return
  end
  session.player.giveEnchantedItem(handle, targetMaterial, 1, slot, nil, nil, false, name, {})
end

function M.clearPlayerInventories(session)
  for _, handle in ipairs(session.alivePlayers()) do
    session.player.clearInventory(handle)
  end
end

return M
