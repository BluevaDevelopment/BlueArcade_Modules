--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local VoteState = require("support.vote_state")

local M = {}

local WAITING_ITEM_ID = "bed_wars_vote_settings"
local VOTE_PERMISSION_BASE = "bluearcade.bedwars.votes"

local CATEGORY_OPTION_SET = {
  hearts = { ["10"] = true, ["20"] = true, ["30"] = true },
  time = { day = true, night = true, sunset = true, sunrise = true },
  weather = { sunny = true, rainy = true },
}
local CATEGORIES = { "hearts", "time", "weather" }

local CLICK = "<green>Click to vote</green>"

local function optionItem(category, option, slot, material, name, flavor)
  return {
    slot = slot, material = material, name = name,
    lore = { "<gray>Votes:</gray> <white>{votes_" .. category .. "_" .. option .. "}</white>", flavor, CLICK },
    actions = { "MODULE;bed_wars;vote " .. category .. " " .. option },
  }
end

local BACK_ITEM = {
  slot = 22, material = "ARROW", name = "<gray>Back</gray>",
  lore = { "<gray>Return to settings.</gray>" },
  actions = { "MODULE;bed_wars;menu main" },
}

local function categoryItem(category, slot, material, name)
  return {
    slot = slot, material = material, name = name,
    lore = { "<gray>Your vote:</gray> <white>{player_vote_" .. category .. "}</white>", CLICK },
    actions = { "MODULE;bed_wars;menu " .. category },
  }
end

-- Defaults; menus/java/<file> and menus/bedrock/<file> in the data folder override them.
local MENUS = {
  main = {
    file = "bed_wars_vote_main.yml",
    title = "<aqua>Bed Wars vote settings</aqua>",
    keys = { "info", "hearts", "time", "weather", "close" },
    items = {
      info = {
        slot = 4, material = "BOOK", name = "<yellow>Match settings</yellow>",
        lore = { "<gray>Vote for the match setup before it starts.</gray>", "<gray>Your votes are shared with everyone.</gray>" },
        actions = {},
      },
      hearts = categoryItem("hearts", 11, "APPLE", "<red>Hearts</red>"),
      time = categoryItem("time", 13, "CLOCK", "<yellow>Time of day</yellow>"),
      weather = categoryItem("weather", 15, "WATER_BUCKET", "<blue>Weather</blue>"),
      close = {
        slot = 22, material = "BARRIER", name = "<red>Close</red>",
        lore = { "<gray>Return to the lobby.</gray>" },
        actions = { "CLOSE" },
      },
    },
  },
  hearts = {
    file = "bed_wars_vote_hearts.yml",
    title = "<red>Vote hearts</red>",
    keys = { "hearts_10", "hearts_20", "hearts_30", "back" },
    items = {
      hearts_10 = optionItem("hearts", "10", 10, "REDSTONE", "<white>10 hearts</white>", "<gray>Classic Bed Wars health.</gray>"),
      hearts_20 = optionItem("hearts", "20", 13, "GOLDEN_APPLE", "<yellow>20 hearts</yellow>", "<gray>Longer fights and more clutch plays.</gray>"),
      hearts_30 = optionItem("hearts", "30", 16, "ENCHANTED_GOLDEN_APPLE", "<light_purple>30 hearts</light_purple>", "<gray>Extra tanky battles.</gray>"),
      back = BACK_ITEM,
    },
  },
  time = {
    file = "bed_wars_vote_time.yml",
    title = "<yellow>Vote time</yellow>",
    keys = { "day", "sunset", "night", "sunrise", "back" },
    items = {
      day = optionItem("time", "day", 10, "SUNFLOWER", "<yellow>Day</yellow>", "<gray>Clear daylight visibility.</gray>"),
      sunset = optionItem("time", "sunset", 12, "ORANGE_DYE", "<gold>Sunset</gold>", "<gray>Warm evening lighting.</gray>"),
      night = optionItem("time", "night", 14, "END_ROD", "<blue>Night</blue>", "<gray>Dark, tense battles.</gray>"),
      sunrise = optionItem("time", "sunrise", 16, "YELLOW_DYE", "<yellow>Sunrise</yellow>", "<gray>Early morning glow.</gray>"),
      back = BACK_ITEM,
    },
  },
  weather = {
    file = "bed_wars_vote_weather.yml",
    title = "<blue>Vote weather</blue>",
    keys = { "sunny", "rainy", "back" },
    items = {
      sunny = optionItem("weather", "sunny", 11, "SUNFLOWER", "<yellow>Sunny</yellow>", "<gray>Clear skies.</gray>"),
      rainy = optionItem("weather", "rainy", 15, "WATER_BUCKET", "<blue>Rainy</blue>", "<gray>Stormy atmosphere.</gray>"),
      back = BACK_ITEM,
    },
  },
}

local function bedrockButton(text, icon, action)
  return {
    text = text,
    image = "https://blueva.net/api/menu/items/1_21_10/minecraft_" .. icon .. ".png",
    actions = { action },
  }
end

local function bedrockOption(category, option, label, icon)
  return bedrockButton(label .. " <gray>({votes_" .. category .. "_" .. option .. "} votes)</gray>", icon,
    "MODULE;bed_wars;vote " .. category .. " " .. option)
end

local BEDROCK_BACK = bedrockButton("<gray>Back</gray>", "arrow", "MODULE;bed_wars;menu main")

MENUS.main.bedrock = {
  content = { "<gray>Vote for the match setup before it starts.</gray>", "<gray>Your votes are shared with everyone.</gray>" },
  buttons = {
    bedrockButton("<red>Hearts</red>", "apple", "MODULE;bed_wars;menu hearts"),
    bedrockButton("<yellow>Time</yellow>", "clock", "MODULE;bed_wars;menu time"),
    bedrockButton("<blue>Weather</blue>", "water_bucket", "MODULE;bed_wars;menu weather"),
    bedrockButton("<red>Close</red>", "barrier", "CLOSE"),
  },
}
MENUS.hearts.bedrock = {
  content = { "<gray>Select the max hearts for the match.</gray>" },
  buttons = {
    bedrockOption("hearts", "10", "<white>10 hearts</white>", "redstone"),
    bedrockOption("hearts", "20", "<yellow>20 hearts</yellow>", "golden_apple"),
    bedrockOption("hearts", "30", "<light_purple>30 hearts</light_purple>", "enchanted_golden_apple"),
    BEDROCK_BACK,
  },
}
MENUS.time.bedrock = {
  content = { "<gray>Pick the time of day.</gray>" },
  buttons = {
    bedrockOption("time", "day", "<yellow>Day</yellow>", "sunflower"),
    bedrockOption("time", "sunset", "<gold>Sunset</gold>", "orange_dye"),
    bedrockOption("time", "night", "<blue>Night</blue>", "end_rod"),
    bedrockOption("time", "sunrise", "<yellow>Sunrise</yellow>", "yellow_dye"),
    BEDROCK_BACK,
  },
}
MENUS.weather.bedrock = {
  content = { "<gray>Choose the match weather.</gray>" },
  buttons = {
    bedrockOption("weather", "sunny", "<yellow>Sunny</yellow>", "sunflower"),
    bedrockOption("weather", "rainy", "<blue>Rainy</blue>", "water_bucket"),
    BEDROCK_BACK,
  },
}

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
  local normalized = value and value:lower() or fallback
  if isOptionValid(category, normalized) then
    return normalized
  end
  return fallback
end

local function getCategoryLabel(session, handle, category)
  return translate(session, handle, "votes.labels.categories." .. category) or ""
end

local function getOptionLabel(session, handle, category, option)
  return translate(session, handle, "votes.labels.options." .. category .. "." .. option) or ""
end

local function formatVoteMessage(session, handle, path, category, option)
  local message = translate(session, handle, path)
  if not message or message:match("^%s*$") then
    return ""
  end
  if category then
    message = message:gsub("{category}", getCategoryLabel(session, handle, category))
  end
  if option then
    message = message:gsub("{option}", getOptionLabel(session, handle, category, option))
  end
  return message
end

local function sendVoteMessage(session, handle, path, category, option)
  local message = formatVoteMessage(session, handle, path, category, option)
  if message == "" then return end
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
  if not voteState then return end

  local waiting = getWaitingVoteState(session.arenaId)
  cleanStaleVotesForArena(waiting, session.arenaId)

  for _, handle in ipairs(session.players()) do
    for _, category in ipairs(CATEGORIES) do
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
  if not voteState then return end

  local hearts = VoteState.resolveWinner(voteState, "hearts")
  local time = VoteState.resolveWinner(voteState, "time")
  local weather = VoteState.resolveWinner(voteState, "weather")

  session.state.selectedHearts = resolveHearts(hearts)
  session.state.selectedTime = time
  session.state.selectedWeather = weather

  local maxHealth = math.max(2.0, session.state.selectedHearts * 2.0)
  for _, handle in ipairs(session.players()) do
    local currentHealth = session.player.health(handle)
    session.player.setMaxHealth(handle, maxHealth)
    session.player.setHealth(handle, math.min(currentHealth, maxHealth))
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
  if not voteState then return end
  broadcastResultForCategory(session, voteState, "hearts", "votes.messages.selected.hearts")
  broadcastResultForCategory(session, voteState, "time", "votes.messages.selected.time")
  broadcastResultForCategory(session, voteState, "weather", "votes.messages.selected.weather")
end

local DEFAULT_OPTIONS = { hearts = "10", time = "day", weather = "sunny" }

local function defaultOption(category)
  return normalizeOption(ba.config.getString("votes.defaults." .. category), category, DEFAULT_OPTIONS[category])
end

local function resolvePlayerVoteLabel(session, handle, voteState, category)
  local vote = voteState and VoteState.getPlayerVote(voteState, handle, category) or nil
  if vote == nil and voteState then
    vote = VoteState.resolveWinner(voteState, category)
  end
  if vote == nil or vote == "" then
    vote = defaultOption(category)
  end
  return getOptionLabel(session, handle, category, vote)
end

local function buildPlaceholders(session, handle, voteState)
  local placeholders = {}
  for _, category in ipairs(CATEGORIES) do
    local winner = voteState and VoteState.resolveWinner(voteState, category) or nil
    if winner == nil or not isOptionValid(category, winner) then
      winner = defaultOption(category)
    end
    placeholders["{selected_" .. category .. "}"] = getOptionLabel(session, handle, category, winner)
    placeholders["{player_vote_" .. category .. "}"] = resolvePlayerVoteLabel(session, handle, voteState, category)
    for option in pairs(CATEGORY_OPTION_SET[category]) do
      local votes = voteState and VoteState.getVotes(voteState, category, option) or 0
      placeholders["{votes_" .. category .. "_" .. option .. "}"] = tostring(votes)
    end
  end
  return placeholders
end

local function fill(text, placeholders)
  if not text then return text end
  return (text:gsub("{[%w_]+}", placeholders))
end

local function readActions(file, path)
  local actions = {}
  for _, action in ipairs(ba.config.getStringListFrom(file, path) or {}) do
    local target = action:match("^OPEN;bed_wars_vote_(%a+)$")
    actions[#actions + 1] = target and ("MODULE;bed_wars;menu " .. target) or action
  end
  return actions
end

local function fillLines(lines, placeholders)
  local out = {}
  for i, line in ipairs(lines or {}) do
    out[i] = fill(line, placeholders)
  end
  return out
end

local function javaItems(def, file, placeholders)
  local custom = ba.config.containsFrom(file, "items")
  local items = {}
  local keys = custom and ba.config.getKeysFrom(file, "items") or def.keys
  for _, key in ipairs(keys) do
    local base = "items." .. key
    local item
    if not custom then
      item = def.items[key]
    elseif ba.config.containsFrom(file, base .. ".item_stack.material") then
      item = {
        slot = ba.config.getIntFrom(file, base .. ".slot", -1),
        material = ba.config.getStringFrom(file, base .. ".item_stack.material", ""):upper(),
        amount = math.max(1, ba.config.getIntFrom(file, base .. ".item_stack.amount", 1)),
        name = ba.config.getStringFrom(file, base .. ".name", ""),
        lore = ba.config.getStringListFrom(file, base .. ".lore"),
        actions = readActions(file, base .. ".actions"),
      }
    end
    if item then
      items[#items + 1] = {
        slot = item.slot, material = item.material, amount = item.amount or 1,
        name = fill(item.name, placeholders),
        lore = fillLines(item.lore, placeholders),
        actions = item.actions,
      }
    end
  end
  return items
end

local function bedrockMenu(def, file, placeholders)
  if not ba.config.containsFrom(file, "buttons") then
    local buttons = {}
    for i, button in ipairs(def.bedrock.buttons) do
      buttons[i] = { text = fill(button.text, placeholders), image = button.image, actions = button.actions }
    end
    return { title = def.title, content = def.bedrock.content, buttons = buttons }
  end
  local buttons = {}
  for _, key in ipairs(ba.config.getKeysFrom(file, "buttons")) do
    local base = "buttons." .. key
    if ba.config.containsFrom(file, base) then
      buttons[#buttons + 1] = {
        text = fill(ba.config.getStringFrom(file, base .. ".text", ""), placeholders),
        image = ba.config.getStringFrom(file, base .. ".image", nil),
        actions = readActions(file, base .. ".actions"),
      }
    end
  end
  return {
    title = ba.config.getStringFrom(file, "menu_name", nil) or ba.config.getStringFrom(file, "menuName", nil),
    content = fillLines(ba.config.getStringListFrom(file, "content"), placeholders),
    buttons = buttons,
  }
end

local function openMenu(session, handle, voteState, menuId)
  local def = MENUS[menuId] or MENUS.main
  local javaFile = "menus/java/" .. def.file
  local placeholders = buildPlaceholders(session, handle, voteState)
  local items = javaItems(def, javaFile, placeholders)
  local bedrock = bedrockMenu(def, "menus/bedrock/" .. def.file, placeholders)
  local title = ba.config.getStringFrom(javaFile, "menu_name", def.title)
  local size = ba.config.getIntFrom(javaFile, "menu_size", 27)
  if session then
    return session.menu.open(handle, title, size, items, {}, bedrock)
  end
  return ba.menu.open(handle, title, size, items, {}, bedrock)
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
    local category = args[2] and args[2]:lower()
    local option = args[3] and args[3]:lower()
    if not category or not option or not isOptionValid(category, option) then
      sendVoteMessage(session, handle, "votes.messages.invalid")
      return true
    end
    if not hasVotePermission(session, handle, category, option) then
      sendVoteMessage(session, handle, "votes.messages.no_permission", category, option)
      return true
    end

    local cooldownRemaining = getRemainingVoteCooldownSeconds(handle)
    if cooldownRemaining > 0 then
      local message = session.config.translation(handle, "votes.messages.cooldown")
      if message and not message:match("^%s*$") then
        session.messages.sendRaw(handle, message:gsub("{time}", tostring(cooldownRemaining)))
      end
      return true
    end

    if voteState then
      local previousVote = VoteState.getPlayerVote(voteState, handle, category)
      VoteState.castVote(voteState, handle, category, option)
      voteCooldowns[handle] = os.clock()

      if previousVote ~= option then
        local voteCount = VoteState.getVotes(voteState, category, option)
        for _, p in ipairs(session.players()) do
          local message = session.config.translation(p, "votes.messages.broadcast")
          if message and not message:match("^%s*$") then
            message = message:gsub("{player}", session.player.name(handle))
              :gsub("{category}", getCategoryLabel(session, p, category))
              :gsub("{option}", getOptionLabel(session, p, category, option))
              :gsub("{votes}", tostring(voteCount))
            session.messages.sendRaw(p, message)
          end
        end
      end
    end
    return true
  end

  openMenu(session, handle, voteState, "main")
  return true
end

local function openMenuWaiting(handle)
  local arenaId = ba.playerUtil.getArena(handle)
  if not arenaId then
    openMenu(nil, handle, M.createVoteState(), "main")
    return true
  end
  local waiting = getWaitingVoteState(arenaId)
  cleanStaleVotesForArena(waiting, arenaId)
  openMenu(nil, handle, waiting, "main")
  return true
end

local function broadcastWaitingVote(handle, category, option, waiting)
  local replacements = {
    ["{player}"] = ba.playerUtil.offlineName(handle) or "",
    ["{votes}"] = tostring(VoteState.getVotes(waiting, category, option)),
  }
  local function send(messages, target)
    local message = ba.config.translation(target, "votes.messages.broadcast")
    if message and not message:match("^%s*$") then
      replacements["{category}"] = getCategoryLabel(nil, target, category)
      replacements["{option}"] = getOptionLabel(nil, target, category, option)
      messages.sendRaw(target, (message:gsub("{%a+}", replacements)))
    end
  end

  local session = ba.session.forPlayer(handle)
  if session then
    for _, target in ipairs(session.players()) do
      send(session.messages, target)
    end
    return
  end
  if not ba.playerUtil.isInWaitingArena(handle) then
    return
  end
  for _, target in ipairs(ba.playerUtil.playersInArena(ba.playerUtil.getArena(handle))) do
    send(ba.messages, target)
  end
end

local function castWaitingVote(handle, args, waiting)
  local category = args[2] and args[2]:lower()
  local option = args[3] and args[3]:lower()
  if not category or not option or not isOptionValid(category, option) then
    sendVoteMessage(nil, handle, "votes.messages.invalid")
    return false
  end
  if not hasVotePermission(nil, handle, category, option) then
    sendVoteMessage(nil, handle, "votes.messages.no_permission", category, option)
    return false
  end

  local cooldownRemaining = getRemainingVoteCooldownSeconds(handle)
  if cooldownRemaining > 0 then
    local message = ba.config.translation(handle, "votes.messages.cooldown")
    if message and not message:match("^%s*$") then
      ba.messages.sendRaw(handle, message:gsub("{time}", tostring(cooldownRemaining)))
    end
    return true
  end

  local previousVote = VoteState.getPlayerVote(waiting, handle, category)
  VoteState.castVote(waiting, handle, category, option)
  voteCooldowns[handle] = os.clock()
  if previousVote ~= option then
    broadcastWaitingVote(handle, category, option, waiting)
  end
  return true
end

function M.handleVoteCommandWithoutContext(handle, args)
  local arenaId = ba.playerUtil.getArena(handle)
  if not arenaId then return true end

  local waiting = getWaitingVoteState(arenaId)
  cleanStaleVotesForArena(waiting, arenaId)

  args = args or {}
  if #args == 0 then
    return openMenuWaiting(handle)
  end

  local action = args[1]:lower()
  if action == "menu" then
    return openMenuWaiting(handle)
  end

  if action == "vote" then
    if not castWaitingVote(handle, args, waiting) then
      return true
    end
    return openMenuWaiting(handle)
  end

  return false
end

function M.handleMenuIdOpen(handle, menuId)
  local simpleName = menuId:match("^bed_wars_vote_(.+)$") or menuId:match("^vote_(.+)$") or menuId
  return M.handleVoteAction(handle, "menu " .. simpleName)
end

function M.handleVoteAction(handle, payload)
  local args = {}
  for word in payload:gmatch("%S+") do
    args[#args + 1] = word
  end

  local session = ba.session.forPlayer(handle)
  if not session then
    return M.handleVoteCommandWithoutContext(handle, args)
  end

  local phase = session.phase()
  if phase == "PLAYING" or phase == "ENDING" or phase == "FINISHED" then
    sendVoteMessage(session, handle, "votes.messages.not_available")
    return true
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
    return M.handleVoteAction(handle, "menu main")
  end)
end

return M
