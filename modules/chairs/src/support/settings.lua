--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local M = {}

function M.load(session)
  local settings = {}

  settings.initialMusicTime = session.config.getDouble("gameplay.initial_music_time", 6.0)
  settings.initialSitTime = session.config.getDouble("gameplay.initial_sit_time", 8.0)
  settings.musicTimeReduction = session.config.getDouble("gameplay.music_time_reduction", 0.35)
  settings.sitTimeReduction = session.config.getDouble("gameplay.sit_time_reduction", 0.4)
  settings.minimumMusicTime = session.config.getDouble("gameplay.minimum_music_time", 2.0)
  settings.minimumSitTime = session.config.getDouble("gameplay.minimum_sit_time", 2.0)
  settings.spawnHeightOffset = session.config.getDouble("seats.spawn_height_offset", 6.0)

  settings.seatTypes = session.config.getStringList("seats.types")
  if #settings.seatTypes == 0 then settings.seatTypes = { "MINECART" } end

  settings.warmupRounds = math.max(0, session.config.getInt("seats.warmup_rounds", 2))
  settings.warmupMaxPlayers = math.max(0, session.config.getInt("seats.warmup_max_players", 0))
  settings.seatReduction = math.max(1, session.config.getInt("seats.seat_reduction", 1))
  settings.minimumSeats = math.max(1, session.config.getInt("seats.minimum_seats", 1))

  settings.musicPlaylist = session.sounds.listModuleTracks("music")

  return settings
end

local function isWarmupRound(settings, round, playersAlive)
  if settings.warmupRounds <= 0 or round > settings.warmupRounds then return false end
  return settings.warmupMaxPlayers <= 0 or playersAlive <= settings.warmupMaxPlayers
end

local function clampSeatCount(playersAlive, configuredSeats)
  return math.max(1, math.min(playersAlive, configuredSeats))
end

function M.resolveSeatCount(settings, round, playersAlive)
  if playersAlive <= 0 then return settings.minimumSeats end
  if isWarmupRound(settings, round, playersAlive) then
    return clampSeatCount(playersAlive, playersAlive)
  end
  return clampSeatCount(playersAlive, math.max(settings.minimumSeats, playersAlive - settings.seatReduction))
end

return M
