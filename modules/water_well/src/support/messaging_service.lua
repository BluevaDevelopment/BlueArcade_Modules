--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local M = {}

function M.sendDescription(session)
  for _, handle in ipairs(session.players()) do
    local description = session.config.translationList(handle, "description")
    for _, line in ipairs(description) do
      session.messages.sendRaw(handle, line)
    end
  end
end

function M.sendCountdownTick(session, secondsLeft)
  for _, handle in ipairs(session.players()) do
    if session.player.isOnline(handle) then
      session.sounds.play(handle, session.coreConfig.getSound("sounds.starting_game.countdown"))
      local title = string.gsub(session.coreConfig.language(handle, "titles.starting_game.title"), "{game_display_name}", "Water Well")
      title = string.gsub(title, "{time}", tostring(secondsLeft))
      local subtitle = string.gsub(session.coreConfig.language(handle, "titles.starting_game.subtitle"), "{game_display_name}", "Water Well")
      subtitle = string.gsub(subtitle, "{time}", tostring(secondsLeft))
      session.titles.sendRaw(handle, title, subtitle, 0, 20, 5)
    end
  end
end

function M.sendCountdownFinish(session)
  for _, handle in ipairs(session.players()) do
    if session.player.isOnline(handle) then
      local title = string.gsub(session.coreConfig.language(handle, "titles.game_started.title"), "{game_display_name}", "Water Well")
      local subtitle = string.gsub(session.coreConfig.language(handle, "titles.game_started.subtitle"), "{game_display_name}", "Water Well")
      session.titles.sendRaw(handle, title, subtitle, 0, 20, 20)
      session.sounds.play(handle, session.coreConfig.getSound("sounds.starting_game.start"))
    end
  end
end

function M.sendActionBar(session, handle, timeLeft)
  local template = session.coreConfig.language(handle, "action_bar.in_game.global")
  if template == nil then return end

  local safeSeconds = math.max(0, timeLeft)
  local message = string.gsub(template, "{time}", string.format("%02d:%02d", math.floor(safeSeconds / 60), safeSeconds % 60))
  message = string.gsub(message, "{round}", tostring(session.currentRound))
  message = string.gsub(message, "{round_max}", tostring(session.maxRounds))
  session.messages.sendActionBar(handle, message)
end

function M.sendWaterLanding(session, handle)
  local message = session.config.translation(handle, "messages.water_landing")
  if message ~= nil then
    session.messages.sendRaw(handle, message)
  end
  session.sounds.play(handle, session.coreConfig.getSound("sounds.in_game.respawn"))
end

function M.sendMissedLanding(session, handle)
  local message = session.config.translation(handle, "messages.missed_landing")
  if message ~= nil then
    session.messages.sendRaw(handle, message)
  end
end

function M.playRespawnSound(session, handle)
  session.sounds.play(handle, session.coreConfig.getSound("sounds.in_game.respawn"))
end

return M
