--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

-- Mirrors legacy CaptureTheWoolVoteService.java. Menus use "MODULE;capture_the_wool;..." actions instead of the legacy
-- YAMLs' "OPEN;<menuId>", since a Lua-built menu is never registered under a static menu id for OPEN; to reach.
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

-- Slot/material layout matches the legacy menu YAMLs exactly.
local MAIN_MENU_BUTTONS = {
  { category = "hearts", slot = 11, material = "APPLE", nameKey = "votes.menu.main.hearts_name" },
  { category = "time", slot = 13, material = "CLOCK", nameKey = "votes.menu.main.time_name" },
  { category = "weather", slot = 15, material = "WATER_BUCKET", nameKey = "votes.menu.main.weather_name" },
}

local CATEGORY_MENU_ITEMS = {
  hearts = {
    { option = "10", slot = 10, material = "REDSTONE", color = "white" },
    { option = "20", slot = 13, material = "GOLDEN_APPLE", color = "yellow" },
    { option = "30", slot = 16, material = "ENCHANTED_GOLDEN_APPLE", color = "light_purple" },
  },
  time = {
    { option = "day", slot = 10, material = "SUNFLOWER", color = "yellow" },
    { option = "sunset", slot = 12, material = "ORANGE_DYE", color = "gold" },
    { option = "night", slot = 14, material = "END_ROD", color = "blue" },
    { option = "sunrise", slot = 16, material = "YELLOW_DYE", color = "yellow" },
  },
  weather = {
    { option = "sunny", slot = 11, material = "SUNFLOWER", color = "yellow" },
    { option = "rainy", slot = 15, material = "WATER_BUCKET", color = "blue" },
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
  return ba.config.translation(nil, key)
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

local function getOptionLore(session, handle, category, option)
  return translate(session, handle, "votes.labels.option_lore." .. category .. "." .. option) or ""
end

local function formatVoteMessage(session, key, category, option)
  local message = translate(session, nil, key)
  if not message or message == "" then
    return ""
  end
  if category then
    message = message:gsub("{category}", getCategoryLabel(session, nil, category))
  end
  if option then
    message = message:gsub("{option}", category and getOptionLabel(session, nil, category, option) or "")
  end
  return message
end

local function sendVoteMessage(session, handle, key, category, option)
  local message = formatVoteMessage(session, key, category, option)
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
end

local function broadcastResultForCategory(session, voteState, category, messageKey)
  local option = VoteState.resolveWinner(voteState, category)
  local sourceKey = VoteState.hasVotes(voteState, category)
    and "votes.messages.selected.sources.popular"
    or "votes.messages.selected.sources.default"
  local source = session.config.translation(nil, sourceKey)
  local message = session.config.translation(nil, messageKey)
  if not message or message == "" then
    return
  end
  message = message:gsub("{option}", getOptionLabel(session, nil, category, option):upper()):gsub("{source}", source or "")
  for _, handle in ipairs(session.players()) do
    session.messages.sendRaw(handle, message)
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

local function buildMainMenuItems(session, handle, voteState)
  local items = {}

  items[#items + 1] = {
    slot = 4,
    material = "BOOK",
    amount = 1,
    name = translate(session, handle, "votes.menu.main.info_name") or "",
    lore = session and session.config.translationList(handle, "votes.menu.main.info_lore") or ba.config.translationList(nil, "votes.menu.main.info_lore"),
    actions = {},
  }

  for _, button in ipairs(MAIN_MENU_BUTTONS) do
    local yourVote = translate(session, handle, "votes.messages.your_vote")
    local playerVote = VoteState.getPlayerVote(voteState, handle, button.category)
    local voteLine = yourVote and yourVote:gsub("{option}", playerVote and getOptionLabel(session, handle, button.category, playerVote) or "-") or ""

    items[#items + 1] = {
      slot = button.slot,
      material = button.material,
      amount = 1,
      name = translate(session, handle, button.nameKey) or button.category,
      lore = { voteLine, translate(session, handle, "votes.messages.click_to_vote") or "" },
      actions = { "MODULE;capture_the_wool;menu " .. button.category },
    }
  end

  items[#items + 1] = {
    slot = 22,
    material = "BARRIER",
    amount = 1,
    name = translate(session, handle, "votes.menu.main.close_name") or "Close",
    lore = { translate(session, handle, "votes.menu.main.close_lore") or "" },
    actions = { "CLOSE" },
  }

  return items
end

local function buildCategoryMenuItems(session, handle, voteState, category)
  local items = {}
  local votesCountTemplate = translate(session, handle, "votes.messages.votes_count") or ""
  local clickToVote = translate(session, handle, "votes.messages.click_to_vote") or ""

  for _, entry in ipairs(CATEGORY_MENU_ITEMS[category]) do
    local votes = VoteState.getVotes(voteState, category, entry.option)
    local votesLine = votesCountTemplate:gsub("{count}", tostring(votes))
    local optionLore = getOptionLore(session, handle, category, entry.option)

    items[#items + 1] = {
      slot = entry.slot,
      material = entry.material,
      amount = 1,
      name = "<" .. entry.color .. ">" .. getOptionLabel(session, handle, category, entry.option) .. "</" .. entry.color .. ">",
      lore = { votesLine, optionLore, clickToVote },
      actions = { "MODULE;capture_the_wool;vote " .. category .. " " .. entry.option },
    }
  end

  items[#items + 1] = {
    slot = 22,
    material = "ARROW",
    amount = 1,
    name = translate(session, handle, "votes.menu.back_name") or "Back",
    lore = { translate(session, handle, "votes.menu.back_lore") or "" },
    actions = { "MODULE;capture_the_wool;menu main" },
  }

  return items
end

local function openMenu(session, handle, voteState, menuId)
  local title
  local items
  if menuId == "hearts" or menuId == "time" or menuId == "weather" then
    title = translate(session, handle, "votes.menu." .. menuId .. ".title") or menuId
    items = buildCategoryMenuItems(session, handle, voteState, menuId)
  else
    title = translate(session, handle, "votes.menu.main.title") or "Capture The Wool - Votes"
    items = buildMainMenuItems(session, handle, voteState)
  end

  if session then
    return session.menu.open(handle, title, 27, items, {})
  end
  return ba.menu.open(handle, title, 27, items, {})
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
      local message = formatVoteMessage(session, "votes.messages.cooldown"):gsub("{time}", tostring(cooldownRemaining))
      if message ~= "" then
        session.messages.sendRaw(handle, message)
      end
      return true
    end

    local previousVote = VoteState.getPlayerVote(voteState, handle, category)
    VoteState.castVote(voteState, handle, category, option)
    voteCooldowns[handle] = os.clock()

    if previousVote ~= option then
      local message = session.config.translation(handle, "votes.messages.broadcast")
      if message and message ~= "" then
        local voteCount = VoteState.getVotes(voteState, category, option)
        message = message:gsub("{player}", session.player.name(handle))
          :gsub("{category}", getCategoryLabel(session, nil, category))
          :gsub("{option}", getOptionLabel(session, nil, category, option))
          :gsub("{votes}", tostring(voteCount))
        for _, p in ipairs(session.players()) do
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
      local message = formatVoteMessage(nil, "votes.messages.cooldown"):gsub("{time}", tostring(cooldownRemaining))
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
      local message = ba.config.translation(nil, "votes.messages.broadcast")
      if message and message ~= "" then
        message = message:gsub("{player}", ba.playerUtil.offlineName(handle) or "")
          :gsub("{category}", getCategoryLabel(nil, nil, category))
          :gsub("{option}", getOptionLabel(nil, nil, category, option))
          :gsub("{votes}", tostring(VoteState.getVotes(waiting, category, option)))
        ba.messages.sendRaw(handle, message)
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
