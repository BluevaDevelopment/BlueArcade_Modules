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
      local title = string.gsub(session.coreConfig.language(handle, "titles.starting_game.title"), "{game_display_name}", "Fast Zone")
      title = string.gsub(title, "{time}", tostring(secondsLeft))
      local subtitle = string.gsub(session.coreConfig.language(handle, "titles.starting_game.subtitle"), "{game_display_name}", "Fast Zone")
      subtitle = string.gsub(subtitle, "{time}", tostring(secondsLeft))
      session.titles.sendRaw(handle, title, subtitle, 0, 20, 5)
    end
  end
end

function M.sendCountdownFinish(session)
  for _, handle in ipairs(session.players()) do
    if session.player.isOnline(handle) then
      local title = string.gsub(session.coreConfig.language(handle, "titles.game_started.title"), "{game_display_name}", "Fast Zone")
      local subtitle = string.gsub(session.coreConfig.language(handle, "titles.game_started.subtitle"), "{game_display_name}", "Fast Zone")
      session.titles.sendRaw(handle, title, subtitle, 0, 20, 20)
      session.sounds.play(handle, session.coreConfig.getSound("sounds.starting_game.start"))
    end
  end
end

-- Everyone gets the same entry of the list, each in their own language.
local function broadcastRandom(session, path, placeholders)
  local roll = math.random()
  for _, handle in ipairs(session.players()) do
    local messages = session.config.translationList(handle, path)
    if #messages > 0 then
      local message = messages[math.floor(roll * #messages) + 1]
      for key, value in pairs(placeholders) do
        message = message:gsub("{" .. key .. "}", function() return value end)
      end
      session.messages.sendRaw(handle, message)
    end
  end
end

function M.broadcastFinish(session, handle, position)
  broadcastRandom(session, "messages.finish.crossed", { player = session.player.name(handle), position = tostring(position) })
end

function M.broadcastDeathMessage(session, handle, path)
  local isSpectator = false
  for _, spectator in ipairs(session.spectators()) do
    if spectator == handle then isSpectator = true end
  end
  if isSpectator then return end

  broadcastRandom(session, path, { player = session.player.name(handle) })
end

return M
