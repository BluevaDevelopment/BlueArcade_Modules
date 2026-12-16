--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local DYE_COLORS = {
  "WHITE", "ORANGE", "MAGENTA", "LIGHT_BLUE", "YELLOW", "LIME", "PINK", "GRAY",
  "LIGHT_GRAY", "CYAN", "PURPLE", "BLUE", "BROWN", "GREEN", "RED", "BLACK",
}

-- Matches BannerPatternUtil.KNOWN_PATTERN_NAMES, minus "BASE" (never offered as a layer).
local PATTERN_NAMES = {
  "BORDER", "BRICKS", "CIRCLE", "CIRCLE_MIDDLE", "CREEPER", "CROSS",
  "CURLY_BORDER", "DIAGONAL_LEFT", "DIAGONAL_RIGHT", "DIAGONAL_LEFT_MIRROR",
  "DIAGONAL_RIGHT_MIRROR", "DIAGONAL_UP_LEFT", "DIAGONAL_UP_RIGHT", "FLOW",
  "FLOWER", "GLOBE", "GRADIENT", "GRADIENT_UP", "GUSTER", "HALF_HORIZONTAL",
  "HALF_HORIZONTAL_BOTTOM", "HALF_HORIZONTAL_MIRROR", "HALF_VERTICAL",
  "HALF_VERTICAL_MIRROR", "HALF_VERTICAL_RIGHT", "MOJANG", "PIGLIN", "RHOMBUS",
  "RHOMBUS_MIDDLE", "SKULL", "SMALL_STRIPES", "SQUARE_BOTTOM_LEFT",
  "SQUARE_BOTTOM_RIGHT", "SQUARE_TOP_LEFT", "SQUARE_TOP_RIGHT", "STRAIGHT_CROSS",
  "STRIPE_BOTTOM", "STRIPE_CENTER", "STRIPE_DOWNLEFT", "STRIPE_DOWNRIGHT",
  "STRIPE_LEFT", "STRIPE_MIDDLE", "STRIPE_RIGHT", "STRIPE_SMALL", "STRIPE_TOP",
  "TRIANGLE_BOTTOM", "TRIANGLE_TOP", "TRIANGLES_BOTTOM", "TRIANGLES_TOP",
}

local BACK_SLOT = 45
local CREATE_SLOT = 49

local M = {}

local function sendMessage(session, handle, path)
  local message = session.config.translation(handle, path)
  if message and message:match("%S") then
    session.messages.sendRaw(handle, message)
  end
end

local function formatEnumName(value)
  local words = {}
  for part in value:lower():gmatch("[^_]+") do
    words[#words + 1] = part:sub(1, 1):upper() .. part:sub(2)
  end
  return table.concat(words, " ")
end

local function contrastColor(baseColor)
  local white = { BLACK = true, BLUE = true, BROWN = true, CYAN = true, GRAY = true, GREEN = true,
    LIGHT_BLUE = true, MAGENTA = true, ORANGE = true, PINK = true, PURPLE = true, RED = true, YELLOW = true }
  if baseColor and white[baseColor] then
    return "WHITE"
  end
  return "BLACK"
end

local function getBuilder(session, handle)
  local builder = session.state.bannerBuilder[handle]
  if not builder then
    builder = { baseColor = nil, layers = {} }
    session.state.bannerBuilder[handle] = builder
  end
  return builder
end

local function withLayer(layers, color, pattern)
  local result = {}
  for i, layer in ipairs(layers) do
    result[i] = layer
  end
  result[#result + 1] = { color = color, pattern = pattern }
  return result
end

local function backItem(session, handle, action)
  return {
    slot = BACK_SLOT, material = "ARROW", amount = 1,
    name = session.config.translation(handle, "options.banner.back") or "Back", lore = {},
    actions = { action },
  }
end

local function createItem(session, handle, builder)
  return {
    slot = CREATE_SLOT, material = builder.baseColor and (builder.baseColor .. "_BANNER") or "WHITE_BANNER", amount = 1,
    name = session.config.translation(handle, "options.banner.create") or "Create Banner",
    lore = { "<gray>Click to add this banner to your inventory.</gray>" },
    actions = { "MODULE;build_battle;options banner create", "CLOSE" },
  }
end

function M.openBaseColorMenu(session, handle)
  session.state.bannerBuilder[handle] = { baseColor = nil, layers = {} }
  local builder = session.state.bannerBuilder[handle]

  local items = {}
  for i, color in ipairs(DYE_COLORS) do
    items[#items + 1] = {
      slot = i - 1, material = color .. "_BANNER", amount = 1, name = "<light_purple>" .. formatEnumName(color), lore = {},
      actions = { "MODULE;build_battle;options banner color " .. color },
    }
  end
  items[#items + 1] = backItem(session, handle, "CLOSE")
  items[#items + 1] = createItem(session, handle, builder)

  local title = session.config.translation(handle, "options.banner.color_title") or "Banner Color"
  session.menu.open(handle, title, 54, items, {}, false)
end

function M.openLayerMenu(session, handle)
  local builder = getBuilder(session, handle)
  local items = {}
  local previews = {}
  local slot = 0
  local available = {}
  for _, name in ipairs(PATTERN_NAMES) do
    if ba.material.bannerPatternExists(name) then available[#available + 1] = name end
  end
  if #available == 0 then available = PATTERN_NAMES end
  for _, pattern in ipairs(available) do
    if slot == BACK_SLOT or slot == CREATE_SLOT then
      slot = slot + 1
    end
    if slot >= 54 then
      break
    end
    items[#items + 1] = {
      slot = slot, material = (builder.baseColor or "WHITE") .. "_BANNER", amount = 1,
      name = "<white>" .. formatEnumName(pattern), lore = { "<gray>Click to add this pattern.</gray>" },
      actions = { "MODULE;build_battle;options banner pattern " .. pattern },
    }
    previews[slot] = withLayer(builder.layers, contrastColor(builder.baseColor), pattern)
    slot = slot + 1
  end
  items[#items + 1] = backItem(session, handle, "CLOSE")
  items[#items + 1] = createItem(session, handle, builder)

  local title = session.config.translation(handle, "options.banner.layer_title") or "Banner Pattern"
  session.menu.open(handle, title, 54, items, {}, false)
  previews[CREATE_SLOT] = builder.layers
  for previewSlot, layers in pairs(previews) do
    session.player.setOpenBanner(handle, previewSlot, builder.baseColor or "WHITE", layers)
  end
end

function M.openLayerColorMenu(session, handle)
  local builder = getBuilder(session, handle)
  local items = {}
  local previews = {}
  local last = builder.layers[#builder.layers]
  local slot = 0
  for _, color in ipairs(DYE_COLORS) do
    if slot == BACK_SLOT or slot == CREATE_SLOT then
      slot = slot + 1
    end
    if slot >= 54 then
      break
    end
    items[#items + 1] = {
      slot = slot, material = color .. "_BANNER", amount = 1, name = "<light_purple>" .. formatEnumName(color),
      lore = { "<gray>Click to use this color.</gray>" },
      actions = { "MODULE;build_battle;options banner pattern_color " .. color },
    }
    if last then
      previews[slot] = withLayer(builder.layers, color, last.pattern)
    end
    slot = slot + 1
  end
  items[#items + 1] = backItem(session, handle, "CLOSE")
  items[#items + 1] = createItem(session, handle, builder)

  local title = session.config.translation(handle, "options.banner.layer_color_title") or "Pattern Color"
  session.menu.open(handle, title, 54, items, {}, false)
  previews[CREATE_SLOT] = builder.layers
  for previewSlot, layers in pairs(previews) do
    session.player.setOpenBanner(handle, previewSlot, builder.baseColor or "WHITE", layers)
  end
end

local function selectBaseColor(session, handle, color)
  local builder = getBuilder(session, handle)
  builder.baseColor = color
  builder.layers = {}
  M.openLayerMenu(session, handle)
end

local function selectPattern(session, handle, pattern)
  local builder = getBuilder(session, handle)
  builder.layers[#builder.layers + 1] = { color = contrastColor(builder.baseColor), pattern = pattern }
  M.openLayerColorMenu(session, handle)
end

local function selectPatternColor(session, handle, color)
  local builder = getBuilder(session, handle)
  local last = builder.layers[#builder.layers]
  if last then
    builder.layers[#builder.layers] = { color = color, pattern = last.pattern }
  end
  M.openLayerMenu(session, handle)
end

local function createFinalBanner(session, handle)
  local builder = getBuilder(session, handle)
  local name = session.config.translation(handle, "options.banner.final_name")
  session.player.giveBannerItem(handle, -1, builder.baseColor, builder.layers, name)
  sendMessage(session, handle, "options.messages.banner_created")
  session.state.bannerBuilder[handle] = nil
end

function M.handleModuleAction(session, handle, args)
  local action = args[2] and args[2]:lower()
  if not action then
    M.openBaseColorMenu(session, handle)
    return true
  elseif action == "color" and args[3] then
    selectBaseColor(session, handle, args[3]:upper())
    return true
  elseif action == "pattern" and args[3] then
    selectPattern(session, handle, args[3]:upper())
    return true
  elseif action == "pattern_color" and args[3] then
    selectPatternColor(session, handle, args[3]:upper())
    return true
  elseif action == "create" then
    createFinalBanner(session, handle)
    return true
  end
  return false
end

return M
