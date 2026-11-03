--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

-- Mirrors legacy RunFromTheBeastStoreService's registration + resolveSelected helpers.
local M = {}

local function readItems(base)
  local items = {}
  for _, itemId in ipairs(ba.config.getStringListFrom("store.yml", base .. ".items.order")) do
    local itemPath = base .. ".items." .. itemId
    items[#items + 1] = {
      id = itemId,
      displayName = ba.config.getStringFrom("store.yml", itemPath .. ".name", itemId),
      icon = ba.config.getStringFrom("store.yml", itemPath .. ".icon"),
      description = ba.config.getStringListFrom("store.yml", itemPath .. ".description"),
      price = ba.config.getIntFrom("store.yml", itemPath .. ".price", 0),
      enabled = ba.config.getBooleanFrom("store.yml", itemPath .. ".enabled", true),
      defaultUnlocked = ba.config.getBooleanFrom("store.yml", itemPath .. ".default_unlocked", false),
    }
  end
  return items
end

local function registerCategoryFromStore(key)
  local base = "category_settings." .. key
  local category = {
    id = ba.config.getStringFrom("store.yml", base .. ".id", key),
    displayName = ba.config.getStringFrom("store.yml", base .. ".name", key),
    icon = ba.config.getStringFrom("store.yml", base .. ".icon"),
    description = ba.config.getStringListFrom("store.yml", base .. ".description"),
    parentCategoryId = ba.config.getStringFrom("store.yml", base .. ".parent_id"),
    type = ba.config.getStringFrom("store.yml", base .. ".type", "SELECTION"),
    enabled = ba.config.getBooleanFrom("store.yml", base .. ".enabled", true),
    sortOrder = ba.config.getIntFrom("store.yml", base .. ".sort_order", 0),
    selectionEnabled = ba.config.getBooleanFrom("store.yml", base .. ".selection_enabled", true),
    randomSelectionEnabled = ba.config.getBooleanFrom("store.yml", base .. ".random_selection_enabled", false),
    randomItemDisplayName = ba.config.getStringFrom("store.yml", base .. ".random_item.display_name", "Random"),
    randomItemIcon = ba.config.getStringFrom("store.yml", base .. ".random_item.icon"),
    randomItemDescription = ba.config.getStringListFrom("store.yml", base .. ".random_item.description"),
  }
  ba.store.registerCategory(category, readItems(base))
end

-- Registers every store.yml category (root, beast_skins, zappers, kits, beast_pass) unconditionally, same as legacy.
function M.registerStoreItems()
  for _, key in ipairs(ba.config.getStringListFrom("store.yml", "categories")) do
    registerCategoryFromStore(key)
  end
end

-- Resolve only enabled selections, including when an administrator disables a category
-- after players have already unlocked or selected items in it.
function M.resolveSelected(session, handle, key)
  local base = "category_settings." .. key
  if not session.config.getBooleanFrom("store.yml", "category_settings.root.enabled", true)
      or not session.config.getBooleanFrom("store.yml", base .. ".enabled", true)
      or not session.config.getBooleanFrom("store.yml", base .. ".selection_enabled", true) then
    return nil
  end
  local id = session.config.getStringFrom("store.yml", base .. ".id", "rftb_" .. key)
  local selected = session.store.resolveSelected(handle, id)
  if selected and session.config.getBooleanFrom("store.yml", base .. ".items." .. selected .. ".enabled", true) then
    return selected
  end
end

-- Mirrors RunFromTheBeastStoreService.resolveSelected("beast_skins"); nil when unconfigured/unselected.
function M.resolveBeastSkin(session, beastHandle)
  return M.resolveSelected(session, beastHandle, "beast_skins")
end

local function itemPath(categoryKey, itemId)
  return "category_settings." .. categoryKey .. ".items." .. itemId
end

local function getItemDisplayName(session, categoryKey, itemId)
  return session.config.getStringFrom("store.yml", itemPath(categoryKey, itemId) .. ".name", itemId)
end

local function getItemDescription(session, categoryKey, itemId)
  return session.config.getStringListFrom("store.yml", itemPath(categoryKey, itemId) .. ".description")
end

local function giveMarkedItem(session, handle, material, amount, marker, displayName, lore)
  session.player.giveEnchantedItem(handle, material, amount, -1, "UNBREAKING", 1, false, displayName, lore, { [marker] = "1" })
end

local function giveShredderPlates(session, handle)
  giveMarkedItem(session, handle, "LIGHT_WEIGHTED_PRESSURE_PLATE",
    math.max(1, session.config.getIntFrom("store.yml", "gameplay.shredder.amount", 4)),
    "rftb_shredder", getItemDisplayName(session, "kits", "shredder"), getItemDescription(session, "kits", "shredder"))
end

function M.giveSelectedKit(session, handle)
  if not session.config.getBooleanFrom("store.yml", "gameplay.enabled", true) then return end
  local selected = M.resolveSelected(session, handle, "kits")
  if not selected then return end

  local kit = selected:lower()
  if kit == "shredder" then
    giveShredderPlates(session, handle)
  elseif kit == "reset_wand" then
    giveShredderPlates(session, handle)
    giveMarkedItem(session, handle, "REDSTONE_TORCH", 1, "rftb_reset_wand",
      getItemDisplayName(session, "kits", selected), getItemDescription(session, "kits", selected))
  end
end

local function blockKey(x, y, z)
  return x .. ":" .. y .. ":" .. z
end

function M.registerShredderTrap(session, location)
  if not location then return end
  local x, y, z = math.floor(location.x), math.floor(location.y), math.floor(location.z)
  session.state.shredderTraps[blockKey(x, y, z)] = { x = x, y = y, z = z, replaced = "AIR", armed = true }
end

function M.triggerShredderTrap(session, handle, location)
  if not location then return false end
  local x, y, z = math.floor(location.x), math.floor(location.y), math.floor(location.z)
  local traps = session.state.shredderTraps
  local trap = traps[blockKey(x, y, z)] or traps[blockKey(x, y - 1, z)]
  if not trap or not trap.armed then return false end

  trap.armed = false
  local duration = math.max(1, session.config.getIntFrom("store.yml", "gameplay.shredder.slow_duration_ticks", 80))
  local amplifier = math.max(0, session.config.getIntFrom("store.yml", "gameplay.shredder.slow_amplifier", 1))
  session.player.addPotionEffect(handle, "SLOW", duration, amplifier, false, true)
  return true
end

function M.resetNearbyTraps(session, center)
  if not center then return 0 end
  local radius = math.max(1.0, session.config.getDoubleFrom("store.yml", "gameplay.reset_wand.radius", 12.0))
  local radiusSquared = radius * radius
  local reset = 0
  for _, trap in pairs(session.state.shredderTraps) do
    local dx, dy, dz = trap.x - center.x, trap.y - center.y, trap.z - center.z
    if not trap.armed and dx * dx + dy * dy + dz * dz <= radiusSquared then
      trap.armed = true
      reset = reset + 1
    end
  end
  return reset
end

function M.restoreShredderTraps(session)
  for _, trap in pairs(session.state.shredderTraps) do
    session.world.setBlockType(trap.x, trap.y, trap.z, trap.replaced)
  end
  session.state.shredderTraps = {}
end

-- Mirrors RunFromTheBeastBeastService.buildBeastWeights's beast_pass ownership check.
function M.hasBeastPass(session, handle)
  local categoryId = session.config.getStringFrom("store.yml", "category_settings.beast_pass.id", "rftb_beast_pass")
  return session.store.isUnlocked(handle, categoryId, "pass")
end

return M
