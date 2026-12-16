--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local M = {}

local function fallbackItems(session)
  local items = {}
  for _, spec in ipairs(session.config.getStringList("armory.fallback_items")) do
    local parts = {}
    for part in spec:gmatch("[^:]+") do
      parts[#parts + 1] = part
    end
    local amount = 1
    if parts[2] then amount = tonumber(parts[2]) end
    if parts[1] and ba.material.exists(parts[1]) and amount and amount == math.floor(amount) then
      items[#items + 1] = { slot = #items, material = parts[1]:upper(), amount = math.floor(amount) }
    end
  end
  return items
end

function M.openArmory(session, handle, x, y, z)
  local allowBeast = session.config.getBoolean("game.allow_beast_loot", true)
  if not allowBeast and session.state.beastId == handle then
    session.messages.sendRaw(handle, session.config.translation(handle, "messages.armory_beast_blocked"))
    return
  end

  local title = session.config.translation(handle, "menus.armory.title") or "Armory"
  local contents = session.world.containerContentsAt(x, y, z)
  if contents and #contents > 0 then
    session.player.openContainerCopy(handle, x, y, z, title, true)
    return
  end

  local menuSize = 54
  local containerSize = session.world.containerSizeAt(x, y, z)
  if containerSize then
    if containerSize % 9 ~= 0 then
      containerSize = (math.floor(containerSize / 9) + 1) * 9
    end
    menuSize = math.max(9, math.min(54, containerSize))
  end

  local items = fallbackItems(session)
  while #items > menuSize do
    items[#items] = nil
  end
  session.player.openClonedInventory(handle, title, menuSize, items)
end

return M
