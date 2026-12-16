--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local M = {}

local function keysOf(file, path, fallback)
  local keys = ba.config.getKeysFrom(file, path)
  if #keys == 0 then
    return fallback
  end
  return keys
end

local function firstString(file, ...)
  for _, path in ipairs({ ... }) do
    if ba.config.containsFrom(file, path) then
      return ba.config.getStringFrom(file, path)
    end
  end
  return nil
end

local function firstInt(file, default, ...)
  for _, path in ipairs({ ... }) do
    if ba.config.containsFrom(file, path) then
      return ba.config.getIntFrom(file, path, default)
    end
  end
  return default
end

function M.java(id, keys)
  local file = "menus/java/" .. id .. ".yml"
  if not ba.config.containsFrom(file, "items") then
    return nil
  end
  local items = {}
  for _, key in ipairs(keysOf(file, "items", keys)) do
    local base = "items." .. key
    if ba.config.containsFrom(file, base .. ".slot") then
      items[#items + 1] = {
        slot = ba.config.getIntFrom(file, base .. ".slot", 0),
        material = firstString(file, base .. ".item_stack.material", base .. ".itemStack.material", base .. ".material"),
        amount = firstInt(file, 1, base .. ".item_stack.amount", base .. ".itemStack.amount", base .. ".amount"),
        skullValue = firstString(file, base .. ".item_stack.skull_value", base .. ".itemStack.skullValue"),
        name = firstString(file, base .. ".name"),
        lore = ba.config.getStringListFrom(file, base .. ".lore"),
        actions = ba.config.getStringListFrom(file, base .. ".actions"),
      }
    end
  end
  return {
    title = firstString(file, "menu_name", "menuName") or "",
    size = firstInt(file, nil, "menu_size", "menuSize"),
    items = items,
  }
end

function M.bedrock(id, keys)
  local file = "menus/bedrock/" .. id .. ".yml"
  if not ba.config.containsFrom(file, "buttons") then
    return nil
  end
  local buttons = {}
  for _, key in ipairs(keysOf(file, "buttons", keys)) do
    local base = "buttons." .. key
    if ba.config.containsFrom(file, base .. ".text") then
      buttons[#buttons + 1] = {
        text = ba.config.getStringFrom(file, base .. ".text"),
        image = firstString(file, base .. ".image"),
        actions = ba.config.getStringListFrom(file, base .. ".actions"),
      }
    end
  end
  return {
    title = firstString(file, "menuName", "menu_name"),
    content = ba.config.getStringListFrom(file, "content"),
    buttons = buttons,
  }
end

function M.open(session, handle, id, keys, placeholders, title, size, items, bedrock)
  local java = M.java(id, keys)
  if java then
    title, size, items = java.title, java.size or size, java.items
  end
  bedrock = M.bedrock(id, keys) or bedrock
  local menu = session and session.menu or ba.menu
  return menu.open(handle, title, size, items, placeholders, bedrock)
end

return M
