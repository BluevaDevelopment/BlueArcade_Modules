--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local M = {}

local function getWoolSlots(session)
  local rawSlots = session.config.getStringList("tagging.inventory_indicator.wool_slots")
  local slots = {}
  for _, entry in ipairs(rawSlots) do
    local n = tonumber(entry)
    if n ~= nil then slots[#slots + 1] = n end
  end
  if #slots == 0 then
    slots = { 3, 5 }
  end
  return slots
end

local function storeSlot(session, handle, slot)
  local stored = session.state.indicatorStoredSlots[handle]
  if stored == nil then
    stored = {}
    session.state.indicatorStoredSlots[handle] = stored
  end
  if stored[slot] ~= nil then return end
  stored[slot] = { token = session.player.snapshotSlot(handle, slot) }
end

local function materialOr(session, path, default)
  local name = session.config.getString(path)
  if name == nil or name == "" or not ba.material.exists(name) then return default end
  return name
end

function M.applyIndicator(session, handle, blinkState)
  if not session.config.getBoolean("tagging.inventory_indicator.enabled", true) then return end

  local tntSlot = session.config.getInt("tagging.inventory_indicator.tnt_slot", 4)
  local primaryWool = materialOr(session, "tagging.inventory_indicator.wool_primary", "RED_WOOL")
  local secondaryWool = materialOr(session, "tagging.inventory_indicator.wool_secondary", "WHITE_WOOL")
  local woolMaterial = blinkState and primaryWool or secondaryWool

  if tntSlot >= 0 and tntSlot < 41 then
    storeSlot(session, handle, tntSlot)
    session.player.giveItem(handle, "TNT", 1, tntSlot)
  end

  for _, slot in ipairs(getWoolSlots(session)) do
    if slot >= 0 and slot < 41 then
      storeSlot(session, handle, slot)
      session.player.giveItem(handle, woolMaterial, 1, slot)
    end
  end

  if session.config.getBoolean("tagging.inventory_indicator.apply_helmet", false) then
    storeSlot(session, handle, 39)
    session.player.giveItem(handle, "TNT", 1, 39)
  end
end

function M.clearIndicator(session, handle)
  local stored = session.state.indicatorStoredSlots[handle]
  if stored == nil then return end

  for slot, item in pairs(stored) do
    session.player.restoreSlot(handle, slot, item.token)
  end
  session.state.indicatorStoredSlots[handle] = nil
end

function M.clearAllIndicators(session)
  session.state.indicatorStoredSlots = {}
end

return M
