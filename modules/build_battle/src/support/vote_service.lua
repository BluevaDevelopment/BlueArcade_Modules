--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local VoteState = require("support.vote_state")

local M = {}

local WAITING_ITEM_ID = "build_battle_vote_theme"
local VOTE_PERMISSION_BASE = "bluearcade.build_battle.votes"
local MENU_COLUMNS = 7
local MAX_OPTIONS = MENU_COLUMNS * 2
local CLOSE_SLOT = 40
local MENU_SIZE = 45
local MENU_TITLE = "<green>Build Battle</green> <gray>-</gray> <yellow>Vote Theme</yellow>"

-- Module-level, shared across every arena this module runs.
local waitingVoteStates = {}
local voteCooldowns = {}

local function toThemeId(theme)
  return (theme:lower():gsub(" ", "_"))
end

local function getThemes()
  return ba.config.getStringList("themes")
end

local function getValidThemeIds()
  local ids = { random = true }
  for _, theme in ipairs(getThemes()) do
    if theme:match("%S") then
      ids[toThemeId(theme)] = true
    end
  end
  return ids
end

-- Themes offered in one vote, drawn at random from the whole list.
local function pickOptions()
  local pool = {}
  local seen = { random = true }
  for _, theme in ipairs(getThemes()) do
    local themeId = toThemeId(theme)
    if theme:match("%S") and not seen[themeId] then
      seen[themeId] = true
      pool[#pool + 1] = theme
    end
  end

  local amount = math.max(1, math.min(ba.config.getInt("votes.options", 5), MAX_OPTIONS, #pool))
  local options = {}
  for i = 1, math.min(amount, #pool) do
    local j = math.random(i, #pool)
    pool[i], pool[j] = pool[j], pool[i]
    options[i] = pool[i]
  end
  return options
end

local function isThemeValid(voteState, theme)
  if theme == "random" then
    return true
  end
  for _, option in ipairs(voteState.options) do
    if toThemeId(option) == theme then
      return true
    end
  end
  return false
end

local function getThemeLabel(theme)
  if not theme then
    return ""
  end
  if theme:lower() == "random" then
    return "Random"
  end
  for _, entry in ipairs(getThemes()) do
    if toThemeId(entry) == theme:lower() then
      return entry
    end
  end
  return theme
end

local function hasThemePermission(session, handle, theme)
  local permission = VOTE_PERMISSION_BASE .. "." .. theme:lower()
  local wildcard = VOTE_PERMISSION_BASE .. ".*"
  if session then
    return session.player.hasPermission(handle, permission) or session.player.hasPermission(handle, wildcard)
  end
  return ba.playerUtil.hasPermission(handle, permission) or ba.playerUtil.hasPermission(handle, wildcard)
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
  local remaining = cooldownSeconds - (os.time() - lastVote)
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
  -- The options stay the same while anyone is still waiting
  for _, other in ipairs(ba.playerUtil.playersInArena(arenaId)) do
    if other ~= playerId then
      return
    end
  end
  waitingVoteStates[arenaId] = nil
end

function M.createVoteState()
  local raw = ba.config.getString("votes.defaults.theme")
  local defaultTheme = "random"
  if raw and raw ~= "" and getValidThemeIds()[raw:lower()] then
    defaultTheme = raw:lower()
  end
  return VoteState.new(defaultTheme, pickOptions())
end

function M.applyPendingVotes(session)
  local voteState = session.state.voteState
  if not voteState then
    return
  end

  local waiting = getWaitingVoteState(session.arenaId)
  cleanStaleVotesForArena(waiting, session.arenaId)
  voteState.options = waiting.options

  for _, handle in ipairs(session.players()) do
    local theme = VoteState.getPlayerVote(waiting, handle)
    if theme then
      VoteState.castVote(voteState, handle, theme)
    end
    voteCooldowns[handle] = nil
  end
  waitingVoteStates[session.arenaId] = nil
end

function M.applyVotes(session)
  local voteState = session.state.voteState
  if not voteState then
    return
  end

  local theme = VoteState.resolveWinner(voteState)
  if theme:lower() == "random" then
    local themes = getThemes()
    if #themes > 0 then
      theme = themes[math.random(#themes)]
    else
      theme = "House"
    end
  end
  session.state.selectedTheme = theme
end

function M.broadcastVoteResults(session)
  local voteState = session.state.voteState
  if not voteState then
    return
  end

  local themeLabel = getThemeLabel(session.state.selectedTheme)
  local sourceKey = VoteState.hasVotes(voteState)
      and "votes.messages.selected.sources.popular"
      or "votes.messages.selected.sources.default"
  for _, handle in ipairs(session.players()) do
    local message = session.config.translation(handle, "votes.messages.selected.theme")
    if message and message:match("%S") then
      message = message:gsub("{theme}", function() return themeLabel end):gsub("{source}", function() return session.config.translation(handle, sourceKey) or "" end)
      if session.player.isOnline(handle) then
        session.messages.sendRaw(handle, message)
      end
    end
  end
end

local function getVotesFor(voteState, themeId)
  if voteState then
    return VoteState.getVotes(voteState, themeId)
  end
  return 0
end

-- Slot of an option, with every row centered. Rows with an even amount leave the middle empty.
local function getOptionSlot(index, total)
  local row = math.ceil(index / MENU_COLUMNS)
  local position = (index - 1) % MENU_COLUMNS
  local inRow = math.min(MENU_COLUMNS, total - (row - 1) * MENU_COLUMNS)
  local half = math.floor(inRow / 2)
  local column = 4 - half + position
  if inRow % 2 == 0 and position >= half then
    column = column + 1
  end
  return row * 9 + column
end

local function buildMenuItems(voteState)
  local items = {}
  local total = #voteState.options

  for index, theme in ipairs(voteState.options) do
    local themeId = toThemeId(theme)
    items[#items + 1] = {
      slot = getOptionSlot(index, total),
      material = "PAPER",
      amount = 1,
      name = "<aqua>" .. theme .. "</aqua>",
      lore = {
        "<gray>Vote for " .. theme .. "</gray>",
        "<gray>Votes:</gray> <white>{votes_theme_" .. themeId .. "}</white>",
        "<green>Click to vote</green>",
      },
      actions = { "MODULE;build_battle;vote theme " .. themeId },
    }
  end

  items[#items + 1] = {
    slot = (math.ceil(total / MENU_COLUMNS) + 1) * 9 + 4,
    material = "ENDER_PEARL",
    amount = 1,
    name = "<light_purple>Random</light_purple>",
    lore = {
      "<gray>Let the game pick a random theme.</gray>",
      "<gray>Votes:</gray> <white>{votes_theme_random}</white>",
      "<green>Click to vote</green>",
    },
    actions = { "MODULE;build_battle;vote theme random" },
  }

  items[#items + 1] = {
    slot = CLOSE_SLOT,
    material = "BARRIER",
    amount = 1,
    name = "<red>Close</red>",
    lore = { "<gray>Close this menu.</gray>" },
    actions = { "CLOSE" },
  }

  return items
end

local function buildMenuPlaceholders(handle, voteState)
  local placeholders = {}
  for themeId in pairs(getValidThemeIds()) do
    placeholders["{votes_theme_" .. themeId .. "}"] = tostring(getVotesFor(voteState, themeId))
  end

  local defaultTheme = ba.config.getString("votes.defaults.theme")
  if voteState then
    placeholders["{selected_theme}"] = getThemeLabel(VoteState.resolveWinner(voteState))
    local option = VoteState.getPlayerVote(voteState, handle) or VoteState.resolveWinner(voteState)
    placeholders["{player_vote_theme}"] = getThemeLabel(option)
  else
    placeholders["{selected_theme}"] = getThemeLabel(defaultTheme)
    placeholders["{player_vote_theme}"] = getThemeLabel(defaultTheme)
  end
  return placeholders
end

local function buildBedrockMenu(voteState)
  local buttons = {}
  for _, theme in ipairs(voteState.options) do
    local themeId = toThemeId(theme)
    buttons[#buttons + 1] = {
      text = "<aqua>" .. theme .. "</aqua> <dark_gray>({votes_theme_" .. themeId .. "})</dark_gray>",
      actions = { "MODULE;build_battle;vote theme " .. themeId },
    }
  end
  buttons[#buttons + 1] = {
    text = "<light_purple>Random</light_purple> <dark_gray>({votes_theme_random})</dark_gray>",
    actions = { "MODULE;build_battle;vote theme random" },
  }
  buttons[#buttons + 1] = { text = "<red>Close</red>", actions = { "CLOSE" } }
  return { title = MENU_TITLE, content = { "<gray>Vote for the build theme.</gray>" }, buttons = buttons }
end

local function openMenu(session, handle, voteState)
  local items = buildMenuItems(voteState)
  local placeholders = buildMenuPlaceholders(handle, voteState)
  if session then
    return session.menu.open(handle, MENU_TITLE, MENU_SIZE, items, placeholders, buildBedrockMenu(voteState))
  end
  return ba.menu.open(handle, MENU_TITLE, MENU_SIZE, items, placeholders, buildBedrockMenu(voteState))
end

function M.handleVoteCommand(session, handle, args)
  if #args == 0 then
    openMenu(session, handle, session.state.voteState)
    return true
  end

  local action = args[1]:lower()
  if action == "menu" then
    openMenu(session, handle, session.state.voteState)
    return true
  end

  if action == "vote" then
    if #args < 3 then
      local invalid = session.config.translation(handle, "votes.messages.invalid")
      if invalid and invalid:match("%S") then
        session.messages.sendRaw(handle, invalid)
      end
      return true
    end

    local theme = args[3]:lower()
    local voteState = session.state.voteState
    if not voteState then
      return true
    end
    if not isThemeValid(voteState, theme) then
      local invalid = session.config.translation(handle, "votes.messages.invalid")
      if invalid and invalid:match("%S") then
        session.messages.sendRaw(handle, invalid)
      end
      return true
    end
    if not hasThemePermission(session, handle, theme) then
      local message = session.config.translation(handle, "votes.messages.no_permission")
      if message then
        local themeLabel = getThemeLabel(theme)
        session.messages.sendRaw(handle, (message:gsub("{theme}", function() return themeLabel end)))
      end
      return true
    end

    local cooldownRemaining = getRemainingVoteCooldownSeconds(handle)
    if cooldownRemaining > 0 then
      local message = session.config.translation(handle, "votes.messages.cooldown")
      if message and message:match("%S") then
        session.messages.sendRaw(handle, (message:gsub("{time}", tostring(cooldownRemaining))))
      end
      return true
    end

    local previousVote = VoteState.getPlayerVote(voteState, handle)
    VoteState.castVote(voteState, handle, theme)
    voteCooldowns[handle] = os.time()

    if previousVote ~= theme then
      local voteCount = VoteState.getVotes(voteState, theme)
      local themeLabel = getThemeLabel(theme)
      for _, p in ipairs(session.players()) do
        local message = session.config.translation(p, "votes.messages.broadcast")
        if message and message:match("%S") then
          message = message:gsub("{player}", function() return session.player.name(handle) end)
            :gsub("{theme}", function() return themeLabel end)
            :gsub("{votes}", tostring(voteCount))
          if session.player.isOnline(p) then
            session.messages.sendRaw(p, message)
          end
        end
      end
    end
    return true
  end

  openMenu(session, handle, session.state.voteState)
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
    openMenu(nil, handle, waiting)
    return true
  end

  local action = args[1]:lower()
  if action == "menu" then
    openMenu(nil, handle, waiting)
    return true
  end

  if action == "vote" then
    if #args < 3 then
      return true
    end

    local theme = args[3]:lower()
    if not isThemeValid(waiting, theme) then
      return true
    end
    if not hasThemePermission(nil, handle, theme) then
      return true
    end

    local cooldownRemaining = getRemainingVoteCooldownSeconds(handle)
    if cooldownRemaining > 0 then
      local message = ba.config.translation(handle, "votes.messages.cooldown")
      if message and message:match("%S") then
        ba.messages.sendRaw(handle, (message:gsub("{time}", tostring(cooldownRemaining))))
      end
      openMenu(nil, handle, waiting)
      return true
    end

    local previousVote = VoteState.getPlayerVote(waiting, handle)
    VoteState.castVote(waiting, handle, theme)
    voteCooldowns[handle] = os.time()

    if previousVote ~= theme then
      local themeLabel = getThemeLabel(theme)
      for _, p in ipairs(ba.playerUtil.playersInArena(arenaId)) do
        local message = ba.config.translation(p, "votes.messages.broadcast")
        if message and message:match("%S") then
          message = message:gsub("{player}", function() return ba.playerUtil.offlineName(handle) or "" end)
            :gsub("{theme}", function() return themeLabel end)
            :gsub("{votes}", tostring(VoteState.getVotes(waiting, theme)))
          ba.messages.sendRaw(p, message)
        end
      end
    end
    openMenu(nil, handle, waiting)
    return true
  end

  return false
end

function M.handleVoteAction(handle, args)
  local session = ba.session.forPlayer(handle)
  if not session then
    return M.handleVoteCommandWithoutContext(handle, args)
  end

  local phase = session.phase()
  if phase == "PLAYING" or phase == "ENDING" or phase == "FINISHED" then
    return false
  end
  if not session.state.voteState then
    return M.handleVoteCommandWithoutContext(handle, args)
  end

  return M.handleVoteCommand(session, handle, args)
end

function M.registerWaitingItem()
  if not ba.config.getBoolean("waiting_items.vote_theme.enabled", true) then
    return
  end
  local material = ba.config.getString("waiting_items.vote_theme.material")
  if not material or not ba.material.exists(material) then
    material = "PAPER"
  end
  local slot = ba.config.getInt("waiting_items.vote_theme.slot", 1)
  local displayName = ba.config.getString("waiting_items.vote_theme.display_name") or ""
  local lore = ba.config.getStringList("waiting_items.vote_theme.lore")
  ba.items.registerWaitingItem(WAITING_ITEM_ID, material, slot, displayName, lore)
end

function M.registerClickHandler()
  ba.items.onClick(WAITING_ITEM_ID, function(handle)
    return M.handleVoteAction(handle, { "menu", "theme" })
  end)
end

return M
