--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local CustomMenu = require("support.custom_menu")
local VoteState = require("support.vote_state")

local M = {}

local WAITING_ITEM_ID = "capture_the_wool_vote_settings"
local VOTE_PERMISSION_BASE = "bluearcade.capture_the_wool.votes"

local CATEGORY_OPTIONS = {
  hearts = { "10", "20", "30" },
  time = { "day", "night", "sunset", "sunrise" },
  weather = { "sunny", "rainy" },
}

local CATEGORY_OPTION_SET = {
  hearts = { ["10"] = true, ["20"] = true, ["30"] = true },
  time = { day = true, night = true, sunset = true, sunrise = true },
  weather = { sunny = true, rainy = true },
}

local IMAGE_BASE = "https://blueva.net/api/menu/items/1_21_10/minecraft_"

local MAIN_MENU_TITLE = "<aqua>Capture The Wool vote settings</aqua>"
local MAIN_MENU_INFO = {
  "<gray>Vote for the match setup before it starts.</gray>",
  "<gray>Your votes are shared with everyone.</gray>",
}

local MAIN_MENU_BUTTONS = {
  { category = "hearts", slot = 11, material = "APPLE", name = "<red>Hearts</red>", bedrockText = "<red>Hearts</red>" },
  { category = "time", slot = 13, material = "CLOCK", name = "<yellow>Time of day</yellow>", bedrockText = "<yellow>Time</yellow>" },
  { category = "weather", slot = 15, material = "WATER_BUCKET", name = "<blue>Weather</blue>", bedrockText = "<blue>Weather</blue>" },
}

local CATEGORY_MENUS = {
  hearts = {
    title = "<red>Vote hearts</red>",
    content = "<gray>Select the max hearts for the match.</gray>",
    items = {
      { option = "10", slot = 10, material = "REDSTONE", name = "<white>10 hearts</white>", lore = "<gray>Classic Capture The Wool health.</gray>" },
      { option = "20", slot = 13, material = "GOLDEN_APPLE", name = "<yellow>20 hearts</yellow>", lore = "<gray>Longer fights and more clutch plays.</gray>" },
      { option = "30", slot = 16, material = "ENCHANTED_GOLDEN_APPLE", name = "<light_purple>30 hearts</light_purple>", lore = "<gray>Extra tanky battles.</gray>" },
    },
  },
  time = {
    title = "<yellow>Vote time</yellow>",
    content = "<gray>Pick the time of day.</gray>",
    items = {
      { option = "day", slot = 10, material = "SUNFLOWER", name = "<yellow>Day</yellow>", lore = "<gray>Clear daylight visibility.</gray>" },
      { option = "sunset", slot = 12, material = "ORANGE_DYE", name = "<gold>Sunset</gold>", lore = "<gray>Warm evening lighting.</gray>" },
      { option = "night", slot = 14, material = "END_ROD", name = "<blue>Night</blue>", lore = "<gray>Dark, tense battles.</gray>" },
      { option = "sunrise", slot = 16, material = "YELLOW_DYE", name = "<yellow>Sunrise</yellow>", lore = "<gray>Early morning glow.</gray>" },
    },
  },
  weather = {
    title = "<blue>Vote weather</blue>",
    content = "<gray>Choose the match weather.</gray>",
    items = {
      { option = "sunny", slot = 11, material = "SUNFLOWER", name = "<yellow>Sunny</yellow>", lore = "<gray>Clear skies.</gray>" },
      { option = "rainy", slot = 15, material = "WATER_BUCKET", name = "<blue>Rainy</blue>", lore = "<gray>Stormy atmosphere.</gray>" },
    },
  },
}

-- Module-level, shared across every arena this module runs - mirrors the legacy service's own
-- instance fields (one CaptureTheWoolVoteService per module, not per arena).
local waitingVoteStates = {}
local voteCooldowns = {}

local function translate(session, handle, key)
  if session then
    return session.config.translation(handle, key)
  end
  return ba.config.translation(handle, key)
end

local function isOptionValid(category, option)
  local set = CATEGORY_OPTION_SET[category]
  return set ~= nil and set[option] == true
end

local function normalizeOption(value, category, fallback)
  local normalized = value and value:gsub("^%s+", ""):gsub("%s+$", ""):lower() or fallback
  if isOptionValid(category, normalized) then
    return normalized
  end
  return fallback
end

local function getCategoryLabel(session, handle, category)
  return translate(session, handle, "votes.labels.categories." .. category) or category
end

local function getOptionLabel(session, handle, category, option)
  return translate(session, handle, "votes.labels.options." .. category .. "." .. option) or option
end

local function formatVoteMessage(session, handle, key, category, option)
  local message = translate(session, handle, key)
  if not message or message == "" then
    return ""
  end
  if category then
    message = message:gsub("{category}", getCategoryLabel(session, handle, category))
  end
  if option then
    message = message:gsub("{option}", category and getOptionLabel(session, handle, category, option) or "")
  end
  return message
end

local function sendVoteMessage(session, handle, key, category, option)
  local message = formatVoteMessage(session, handle, key, category, option)
  if message == "" then
    return
  end
  if session then
    session.messages.sendRaw(handle, message)
  else
    ba.messages.sendRaw(handle, message)
  end
end

local function hasVotePermission(session, handle, category, option)
  local wildcard = VOTE_PERMISSION_BASE .. ".*"
  local categoryWildcard = VOTE_PERMISSION_BASE .. "." .. category .. ".*"
  local exact = VOTE_PERMISSION_BASE .. "." .. category .. "." .. option
  if session then
    return session.player.hasPermission(handle, wildcard)
      or session.player.hasPermission(handle, categoryWildcard)
      or session.player.hasPermission(handle, exact)
  end
  return ba.playerUtil.hasPermission(handle, wildcard)
    or ba.playerUtil.hasPermission(handle, categoryWildcard)
    or ba.playerUtil.hasPermission(handle, exact)
end

local function getVoteCooldownSeconds()
  return ba.config.getInt("votes.cooldown_seconds", 5)
end

local function getRemainingVoteCooldownSeconds(handle)
  local cooldownSeconds = getVoteCooldownSeconds()
  if cooldownSeconds <= 0 then
    return 0
  end
  local lastVote = voteCooldowns[handle]
  if not lastVote then
    return 0
  end
  local remaining = cooldownSeconds - (os.clock() - lastVote)
  if remaining <= 0 then
    return 0
  end
  return math.ceil(remaining)
end

local function getWaitingVoteState(arenaId)
  local existing = waitingVoteStates[arenaId]
  if existing then
    return existing
  end
  local created = M.createVoteState()
  waitingVoteStates[arenaId] = created
  return created
end

local function cleanStaleVotesForArena(state, arenaId)
  for _, playerId in ipairs(VoteState.getVoterIds(state)) do
    local currentArena = ba.playerUtil.getArena(playerId)
    if currentArena == nil or currentArena ~= arenaId then
      VoteState.clearPlayerVotes(state, playerId)
    end
  end
end

function M.clearActiveVote(session, playerId)
  local voteState = session.state.voteState
  if voteState then
    VoteState.clearPlayerVotes(voteState, playerId)
  end
end

function M.clearWaitingVote(arenaId, playerId)
  voteCooldowns[playerId] = nil
  local state = waitingVoteStates[arenaId]
  if not state then
    return
  end
  VoteState.clearPlayerVotes(state, playerId)
  if #VoteState.getVoterIds(state) == 0 then
    waitingVoteStates[arenaId] = nil
  end
end

function M.createVoteState()
  local defaults = {
    hearts = normalizeOption(ba.config.getString("votes.defaults.hearts"), "hearts", "10"),
    time = normalizeOption(ba.config.getString("votes.defaults.time"), "time", "day"),
    weather = normalizeOption(ba.config.getString("votes.defaults.weather"), "weather", "sunny"),
  }
  return VoteState.new(defaults)
end

function M.applyPendingVotes(session)
  local voteState = session.state.voteState
  if not voteState or #session.players() == 0 then
    return
  end

  local waiting = getWaitingVoteState(session.arenaId)
  cleanStaleVotesForArena(waiting, session.arenaId)

  for _, handle in ipairs(session.players()) do
    for category in pairs(CATEGORY_OPTIONS) do
      local option = VoteState.getPlayerVote(waiting, handle, category)
      if option then
        VoteState.castVote(voteState, handle, category, option)
      end
    end
    voteCooldowns[handle] = nil
  end
  waitingVoteStates[session.arenaId] = nil
end

local function resolveHearts(option)
  if option == "20" then return 20 end
  if option == "30" then return 30 end
  return 10
end

local function timeTicksFor(option)
  if option == "night" then return 13000 end
  if option == "sunset" then return 12000 end
  if option == "sunrise" then return 23000 end
  return 1000
end

function M.applyVotes(session)
  local voteState = session.state.voteState
  if not voteState then
    return
  end

  local hearts = VoteState.resolveWinner(voteState, "hearts")
  local time = VoteState.resolveWinner(voteState, "time")
  local weather = VoteState.resolveWinner(voteState, "weather")

  session.state.selectedHearts = resolveHearts(hearts)
  session.state.selectedTime = time
  session.state.selectedWeather = weather

  local maxHealth = math.max(2.0, session.state.selectedHearts * 2.0)
  for _, handle in ipairs(session.players()) do
    session.player.setMaxHealth(handle, maxHealth)
    session.player.setHealth(handle, math.min(maxHealth, session.player.maxHealth(handle)))
  end

  session.world.setTime(timeTicksFor(time))

  local rainy = weather == "rainy"
  session.world.setStorm(rainy)
  session.world.setThundering(false)
  session.world.setWeatherDuration(rainy and 24000 or 0)
  session.world.setThunderDuration(0)
end

local function broadcastResultForCategory(session, voteState, category, messageKey)
  local option = VoteState.resolveWinner(voteState, category)
  local sourceKey = VoteState.hasVotes(voteState, category)
    and "votes.messages.selected.sources.popular"
    or "votes.messages.selected.sources.default"
  for _, handle in ipairs(session.players()) do
    local message = session.config.translation(handle, messageKey)
    if message and message ~= "" then
      message = message:gsub("{option}", getOptionLabel(session, handle, category, option):upper())
        :gsub("{source}", session.config.translation(handle, sourceKey) or "")
      session.messages.sendRaw(handle, message)
    end
  end
end

function M.broadcastVoteResults(session)
  local voteState = session.state.voteState
  if not voteState then
    return
  end
  broadcastResultForCategory(session, voteState, "hearts", "votes.messages.selected.hearts")
  broadcastResultForCategory(session, voteState, "time", "votes.messages.selected.time")
  broadcastResultForCategory(session, voteState, "weather", "votes.messages.selected.weather")
end

local function image(material)
  return IMAGE_BASE .. material:lower() .. ".png"
end

local function buildMainMenu(session, handle, voteState)
  local items = {
    { slot = 4, material = "BOOK", amount = 1, name = "<yellow>Match settings</yellow>", lore = MAIN_MENU_INFO, actions = {} },
  }
  local buttons = {}

  for _, button in ipairs(MAIN_MENU_BUTTONS) do
    local playerVote = VoteState.getPlayerVote(voteState, handle, button.category)
    local label = playerVote and getOptionLabel(session, handle, button.category, playerVote) or "-"
    local actions = { "MODULE;capture_the_wool;menu " .. button.category }
    items[#items + 1] = {
      slot = button.slot,
      material = button.material,
      amount = 1,
      name = button.name,
      lore = { "<gray>Your vote:</gray> <white>" .. label .. "</white>", "<green>Click to vote</green>" },
      actions = actions,
    }
    buttons[#buttons + 1] = { text = button.bedrockText, image = image(button.material), actions = actions }
  end

  items[#items + 1] = {
    slot = 22, material = "BARRIER", amount = 1, name = "<red>Close</red>",
    lore = { "<gray>Return to the lobby.</gray>" }, actions = { "CLOSE" },
  }
  buttons[#buttons + 1] = { text = "<red>Close</red>", image = image("barrier"), actions = { "CLOSE" } }

  return MAIN_MENU_TITLE, items, { title = MAIN_MENU_TITLE, content = MAIN_MENU_INFO, buttons = buttons }
end

local function buildCategoryMenu(voteState, category)
  local menu = CATEGORY_MENUS[category]
  local items = {}
  local buttons = {}

  for _, entry in ipairs(menu.items) do
    local votes = tostring(VoteState.getVotes(voteState, category, entry.option))
    local actions = { "MODULE;capture_the_wool;vote " .. category .. " " .. entry.option }
    items[#items + 1] = {
      slot = entry.slot,
      material = entry.material,
      amount = 1,
      name = entry.name,
      lore = { "<gray>Votes:</gray> <white>" .. votes .. "</white>", entry.lore, "<green>Click to vote</green>" },
      actions = actions,
    }
    buttons[#buttons + 1] = { text = entry.name .. " <gray>(" .. votes .. " votes)</gray>", image = image(entry.material), actions = actions }
  end

  local back = { "MODULE;capture_the_wool;menu main" }
  items[#items + 1] = {
    slot = 22, material = "ARROW", amount = 1, name = "<gray>Back</gray>",
    lore = { "<gray>Return to settings.</gray>" }, actions = back,
  }
  buttons[#buttons + 1] = { text = "<gray>Back</gray>", image = image("arrow"), actions = back }

  return menu.title, items, { title = menu.title, content = { menu.content }, buttons = buttons }
end

local MENU_KEYS = {
  main = { "info", "hearts", "time", "weather", "close" },
  hearts = { "hearts_10", "hearts_20", "hearts_30", "back" },
  time = { "day", "sunset", "night", "sunrise", "back" },
  weather = { "sunny", "rainy", "back" },
}

local function menuPlaceholders(session, handle, voteState)
  local placeholders = {}
  for category, options in pairs(CATEGORY_OPTION_SET) do
    local vote = VoteState.getPlayerVote(voteState, handle, category)
    placeholders["{player_vote_" .. category .. "}"] = vote and getOptionLabel(session, handle, category, vote) or "-"
    placeholders["{selected_" .. category .. "}"] = getOptionLabel(session, handle, category, VoteState.resolveWinner(voteState, category))
    for option in pairs(options) do
      placeholders["{votes_" .. category .. "_" .. option .. "}"] = tostring(VoteState.getVotes(voteState, category, option))
    end
  end
  return placeholders
end

local function openMenu(session, handle, voteState, menuId)
  local title, items, bedrock
  if CATEGORY_MENUS[menuId] then
    title, items, bedrock = buildCategoryMenu(voteState, menuId)
  else
    menuId = "main"
    title, items, bedrock = buildMainMenu(session, handle, voteState)
  end

  return CustomMenu.open(session, handle, "capture_the_wool_vote_" .. menuId, MENU_KEYS[menuId],
    menuPlaceholders(session, handle, voteState), title, 27, items, bedrock)
end

local function mapMenuId(id)
  if id == "hearts" or id == "time" or id == "weather" then
    return id
  end
  return "main"
end

function M.handleVoteCommand(session, handle, args)
  local voteState = session.state.voteState

  if #args == 0 then
    openMenu(session, handle, voteState, "main")
    return true
  end

  local action = args[1]:lower()
  if action == "menu" then
    openMenu(session, handle, voteState, mapMenuId(args[2]))
    return true
  end

  if action == "vote" then
    if #args < 3 then
      sendVoteMessage(session, handle, "votes.messages.invalid")
      return true
    end

    local category = args[2]:lower()
    local option = args[3]:lower()
    if not isOptionValid(category, option) then
      sendVoteMessage(session, handle, "votes.messages.invalid")
      return true
    end
    if not hasVotePermission(session, handle, category, option) then
      sendVoteMessage(session, handle, "votes.messages.no_permission", category, option)
      return true
    end
    if not voteState then
      return true
    end

    local cooldownRemaining = getRemainingVoteCooldownSeconds(handle)
    if cooldownRemaining > 0 then
      local message = formatVoteMessage(session, handle, "votes.messages.cooldown"):gsub("{time}", tostring(cooldownRemaining))
      if message ~= "" then
        session.messages.sendRaw(handle, message)
      end
      return true
    end

    local previousVote = VoteState.getPlayerVote(voteState, handle, category)
    VoteState.castVote(voteState, handle, category, option)
    voteCooldowns[handle] = os.clock()

    if previousVote ~= option then
      local voteCount = VoteState.getVotes(voteState, category, option)
      for _, p in ipairs(session.players()) do
        local message = session.config.translation(p, "votes.messages.broadcast")
        if message and message ~= "" then
          message = message:gsub("{player}", session.player.name(handle))
            :gsub("{category}", getCategoryLabel(session, p, category))
            :gsub("{option}", getOptionLabel(session, p, category, option))
            :gsub("{votes}", tostring(voteCount))
          session.messages.sendRaw(p, message)
        end
      end
    end
    return true
  end

  openMenu(session, handle, voteState, "main")
  return true
end

function M.handleVoteCommandWithoutContext(handle, args)
  local arenaId = ba.playerUtil.getArena(handle)
  if not arenaId then
    return true
  end

  local waiting = getWaitingVoteState(arenaId)
  cleanStaleVotesForArena(waiting, arenaId)

  args = args or {}
  if #args == 0 then
    openMenu(nil, handle, waiting, "main")
    return true
  end

  local action = args[1]:lower()
  if action == "menu" then
    openMenu(nil, handle, waiting, mapMenuId(args[2]))
    return true
  end

  if action == "vote" then
    if #args < 3 then
      sendVoteMessage(nil, handle, "votes.messages.invalid")
      return true
    end

    local category = args[2]:lower()
    local option = args[3]:lower()
    if not isOptionValid(category, option) then
      sendVoteMessage(nil, handle, "votes.messages.invalid")
      return true
    end
    if not hasVotePermission(nil, handle, category, option) then
      sendVoteMessage(nil, handle, "votes.messages.no_permission", category, option)
      return true
    end

    local cooldownRemaining = getRemainingVoteCooldownSeconds(handle)
    if cooldownRemaining > 0 then
      local message = formatVoteMessage(nil, handle, "votes.messages.cooldown"):gsub("{time}", tostring(cooldownRemaining))
      if message ~= "" then
        ba.messages.sendRaw(handle, message)
      end
      openMenu(nil, handle, waiting, "main")
      return true
    end

    local previousVote = VoteState.getPlayerVote(waiting, handle, category)
    VoteState.castVote(waiting, handle, category, option)
    voteCooldowns[handle] = os.clock()

    if previousVote ~= option and ba.playerUtil.isInWaitingArena(handle) then
      for _, target in ipairs(ba.playerUtil.playersInArena(arenaId)) do
        local message = ba.config.translation(target, "votes.messages.broadcast")
        if message and message ~= "" then
          message = message:gsub("{player}", ba.playerUtil.offlineName(handle) or "")
            :gsub("{category}", getCategoryLabel(nil, target, category))
            :gsub("{option}", getOptionLabel(nil, target, category, option))
            :gsub("{votes}", tostring(VoteState.getVotes(waiting, category, option)))
          ba.messages.sendRaw(target, message)
        end
      end
    end
    openMenu(nil, handle, waiting, "main")
    return true
  end

  return false
end

-- The single entry point both the lobby waiting-item click and the menu-action handler dispatch
-- through - mirrors legacy CaptureTheWoolGame.handleVoteCommand's own context-or-not routing.
function M.handleVoteAction(handle, args)
  local session = ba.session.forPlayer(handle)
  if not session then
    return M.handleVoteCommandWithoutContext(handle, args)
  end

  local phase = session.phase()
  if phase == "PLAYING" or phase == "ENDING" or phase == "FINISHED" then
    return false
  end

  return M.handleVoteCommand(session, handle, args)
end

function M.openMenuById(handle, menuId)
  local name = menuId:gsub("^capture_the_wool_vote_", ""):gsub("^vote_", "")
  local session = ba.session.forPlayer(handle)
  if session and session.state and session.state.voteState then
    return openMenu(session, handle, session.state.voteState, mapMenuId(name:lower()))
  end
  local arenaId = ba.playerUtil.getArena(handle)
  local state
  if arenaId then
    state = getWaitingVoteState(arenaId)
    cleanStaleVotesForArena(state, arenaId)
  else
    state = M.createVoteState()
  end
  return openMenu(nil, handle, state, mapMenuId(name:lower()))
end

function M.registerWaitingItem()
  if not ba.config.getBoolean("waiting_items.vote_settings.enabled", true) then
    return
  end
  local material = ba.config.getString("waiting_items.vote_settings.material") or "NAME_TAG"
  local slot = ba.config.getInt("waiting_items.vote_settings.slot", 1)
  local displayName = ba.config.getString("waiting_items.vote_settings.display_name") or ""
  local lore = ba.config.getStringList("waiting_items.vote_settings.lore")
  ba.items.registerWaitingItem(WAITING_ITEM_ID, material, slot, displayName, lore)
end

function M.registerClickHandler()
  ba.items.onClick(WAITING_ITEM_ID, function(handle)
    return M.handleVoteAction(handle, { "menu", "main" })
  end)
end

return M
