--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local messagingService = require("support.messaging_service")
local statsService = require("support.stats_service")
local loadoutService = require("support.loadout_service")

local M = {}

local DEFAULT_GAME_TIME = 180

local WOOL_COLORS = {
  "WHITE_WOOL", "ORANGE_WOOL", "MAGENTA_WOOL", "LIGHT_BLUE_WOOL", "YELLOW_WOOL", "LIME_WOOL",
  "PINK_WOOL", "GRAY_WOOL", "LIGHT_GRAY_WOOL", "CYAN_WOOL", "PURPLE_WOOL", "BLUE_WOOL",
  "BROWN_WOOL", "GREEN_WOOL", "RED_WOOL", "BLACK_WOOL",
}

local function randomWool()
  return WOOL_COLORS[math.random(#WOOL_COLORS)]
end

local function formatTime(seconds)
  if seconds < 0 then seconds = 0 end
  return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function xor16(a, b)
  local result, bit = 0, 1
  for _ = 1, 16 do
    if a % 2 ~= b % 2 then result = result + bit end
    a, b, bit = math.floor(a / 2), math.floor(b / 2), bit * 2
  end
  return result
end

local function uuidHash(handle)
  local hex = string.gsub(handle, "-", "")
  if #hex ~= 32 or string.find(hex, "%X") then return 0 end
  local hash = 0
  for i = 1, 32, 4 do
    hash = xor16(hash, tonumber(string.sub(hex, i, i + 3), 16))
  end
  return hash
end

local function addScore(session, handle, amount)
  if session.state.scores[handle] == nil then
    session.state.scoreSeq = session.state.scoreSeq + 1
    session.state.scoreOrder[handle] = session.state.scoreSeq
  end
  session.state.scores[handle] = (session.state.scores[handle] or 0) + amount
end

-- Ties keep java.util.concurrent.ConcurrentHashMap iteration order, resizes included.
local function insertionSlots(session)
  local keys = {}
  for handle, seq in pairs(session.state.scoreOrder) do keys[seq] = handle end
  local size, bins = 16, {}
  for count, handle in ipairs(keys) do
    local index = uuidHash(handle) % size
    bins[index] = bins[index] or {}
    table.insert(bins[index], handle)
    if count >= size - size / 4 then
      local grown = {}
      for i = 0, size - 1 do
        local bin = bins[i]
        if bin ~= nil then
          local function high(h) return uuidHash(h) % (size * 2) >= size end
          local lastRun = 1
          for j = 2, #bin do
            if high(bin[j]) ~= high(bin[lastRun]) then lastRun = j end
          end
          local lists = { [false] = {}, [true] = {} }
          for j = lastRun, #bin do table.insert(lists[high(bin[j])], bin[j]) end
          for j = 1, lastRun - 1 do table.insert(lists[high(bin[j])], 1, bin[j]) end
          if #lists[false] > 0 then grown[i] = lists[false] end
          if #lists[true] > 0 then grown[i + size] = lists[true] end
        end
      end
      size, bins = size * 2, grown
    end
  end
  local slots, position = {}, 0
  for i = 0, size - 1 do
    for _, handle in ipairs(bins[i] or {}) do
      position = position + 1
      slots[handle] = position
    end
  end
  return slots
end

local function topPlayersByScore(session, limit)
  local slots = insertionSlots(session)
  local entries = {}
  for handle, score in pairs(session.state.scores) do
    entries[#entries + 1] = { handle = handle, score = score, name = session.player.name(handle) or "???" }
  end
  table.sort(entries, function(a, b)
    if a.score ~= b.score then return a.score > b.score end
    return slots[a.handle] < slots[b.handle]
  end)
  if limit == nil then return entries end
  local top = {}
  for i = 1, math.min(limit, #entries) do
    top[i] = entries[i]
  end
  return top
end

local function playerPosition(session, handle)
  local top = topPlayersByScore(session, nil)
  for i, entry in ipairs(top) do
    if entry.handle == handle then return i end
  end
  return #top + 1
end

local function placeholders(session, handle)
  local result = {}
  local top = topPlayersByScore(session, 5)
  for i = 1, 5 do
    if top[i] ~= nil then
      result["place_" .. i] = top[i].name
      result["score_" .. i] = tostring(top[i].score)
    else
      result["place_" .. i] = "-"
      result["score_" .. i] = "0"
    end
  end
  result.player_score = tostring(session.state.scores[handle] or 0)
  result.player_position = tostring(playerPosition(session, handle))
  return result
end

function M.getCustomPlaceholders(session, handle)
  return placeholders(session, handle)
end

local function handleWin(session, handle)
  if session.state.winnerCredited then return end
  session.state.winnerCredited = true
  statsService.recordWin(session, handle)
end

local function blockKey(location)
  return math.floor(location.x) .. "," .. math.floor(location.y) .. "," .. math.floor(location.z)
end

function M.handleWaterLanding(session, handle, blockLocation)
  local key = blockKey(blockLocation)
  if session.state.changedBlocks[key] == nil then
    session.state.changedBlocks[key] = blockLocation
  end
  session.world.setBlockType(math.floor(blockLocation.x), math.floor(blockLocation.y), math.floor(blockLocation.z), randomWool())

  addScore(session, handle, 2)
  statsService.recordWaterLanding(session, handle)
  messagingService.sendWaterLanding(session, handle)
end

function M.handleMissedLanding(session, handle)
  addScore(session, handle, -1)
  messagingService.sendMissedLanding(session, handle)
  session.respawnPlayer(handle)
end

function M.handlePlayerRespawn(session, handle)
  loadoutService.applyRespawnEffects(session, handle)
  messagingService.playRespawnSound(session, handle)
end

local function restoreBlocks(session)
  for _, location in pairs(session.state.changedBlocks) do
    session.world.setBlockType(math.floor(location.x), math.floor(location.y), math.floor(location.z), "WATER")
  end
  session.state.changedBlocks = {}
end

local function isSpectator(session, handle)
  for _, spectator in ipairs(session.spectators()) do
    if spectator == handle then return true end
  end
  return false
end

local function endGameOnce(session)
  if session.state.ended then return end
  session.state.ended = true
  session.scheduler.cancelArenaTasks()

  local top = topPlayersByScore(session, nil)
  if #top > 0 then
    if session.player.isOnline(top[1].handle) then
      session.setWinner(top[1].handle)
      handleWin(session, top[1].handle)
    end

    for i = 2, #top do
      if session.player.isOnline(top[i].handle) and not isSpectator(session, top[i].handle) then
        session.finishPlayer(top[i].handle)
      end
    end
  end

  session.endGame()
end

local function startGameTimer(session)
  local gameTime = session.dataAccess.getGameDataNumber("basic.time")
  if gameTime == nil or gameTime == 0 then gameTime = DEFAULT_GAME_TIME end
  session.state.timeLeft = math.floor(gameTime)

  session.scheduler.runTimer("arena_" .. session.arenaId .. "_water_well_timer", function()
    if session.state.ended then
      session.scheduler.cancelTask("arena_" .. session.arenaId .. "_water_well_timer")
      return
    end

    session.state.timeLeft = session.state.timeLeft - 1

    if session.state.timeLeft <= 0 then
      endGameOnce(session)
      return
    end

    for _, handle in ipairs(session.players()) do
      if session.player.isOnline(handle) then
        messagingService.sendActionBar(session, handle, session.state.timeLeft)

        local entries = placeholders(session, handle)
        entries.time = formatTime(session.state.timeLeft)
        entries.round = tostring(session.currentRound)
        entries.round_max = tostring(session.maxRounds)
        entries.spectators = tostring(#session.spectators())
        session.scoreboard.updateModule(handle, entries)
      end
    end
  end, 0, 20)
end

function M.handleStart(session)
  session.scheduler.cancelArenaTasks()

  session.state = {
    scores = {},
    scoreOrder = {},
    scoreSeq = 0,
    changedBlocks = {},
    ended = false,
    winnerCredited = false,
    timeLeft = 0,
  }

  messagingService.sendDescription(session)
end

function M.handleCountdownTick(session, secondsLeft)
  messagingService.sendCountdownTick(session, secondsLeft)
end

function M.handleCountdownFinish(session)
  messagingService.sendCountdownFinish(session)
end

function M.handleGameStart(session)
  startGameTimer(session)

  for _, handle in ipairs(session.players()) do
    session.player.setGameMode(handle, "ADVENTURE")
    loadoutService.giveStartingItems(session, handle)
    loadoutService.applyStartingEffects(session, handle)
    session.scoreboard.showModule(handle)
  end
end

function M.handleEnd(session)
  session.scheduler.cancelArenaTasks()
  restoreBlocks(session)
  for _, handle in ipairs(session.players()) do
    statsService.recordGamePlayed(session, handle)
  end
end

function M.handleDisable(session)
  session.scheduler.cancelArenaTasks()
end

return M
