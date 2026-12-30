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
    local description = session.config.translationList(handle, "description.default")
    for _, line in ipairs(description) do
      session.messages.sendRaw(handle, line)
    end
  end
end

function M.sendCountdownTick(session, secondsLeft)
  for _, handle in ipairs(session.players()) do
    session.sounds.play(handle, session.coreConfig.getSound("sounds.starting_game.countdown"))
    local title = string.gsub(session.coreConfig.language(handle, "titles.starting_game.title"), "{game_display_name}", "Block Party")
    title = string.gsub(title, "{time}", tostring(secondsLeft))
    local subtitle = string.gsub(session.coreConfig.language(handle, "titles.starting_game.subtitle"), "{game_display_name}", "Block Party")
    subtitle = string.gsub(subtitle, "{time}", tostring(secondsLeft))
    session.titles.sendRaw(handle, title, subtitle, 0, 20, 5)
  end
end

function M.sendCountdownFinish(session)
  for _, handle in ipairs(session.players()) do
    local title = string.gsub(session.coreConfig.language(handle, "titles.game_started.title"), "{game_display_name}", "Block Party")
    local subtitle = string.gsub(session.coreConfig.language(handle, "titles.game_started.subtitle"), "{game_display_name}", "Block Party")
    session.titles.sendRaw(handle, title, subtitle, 0, 20, 20)
    session.sounds.play(handle, session.coreConfig.getSound("sounds.starting_game.start"))
  end
end

function M.sendStartTitle(session)
  for _, handle in ipairs(session.players()) do
    local title = string.gsub(session.coreConfig.language(handle, "titles.game_started.title"), "{game_display_name}", "Block Party")
    local subtitle = string.gsub(session.coreConfig.language(handle, "titles.game_started.subtitle"), "{game_display_name}", "Block Party")
    session.titles.sendRaw(handle, title, subtitle, 0, 20, 10)
  end
end

local function isSpectator(session, handle)
  for _, spectator in ipairs(session.spectators()) do
    if spectator == handle then return true end
  end
  return false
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

function M.broadcastDeathMessage(session, victim)
  if isSpectator(session, victim) then return end

  broadcastRandom(session, "messages.deaths.generic", { victim = session.player.name(victim) })
end

function M.sendRoundStarting(session, round)
  for _, handle in ipairs(session.players()) do
    session.messages.sendRaw(handle, (string.gsub(session.config.translation(handle, "messages.round.starting"), "{bp_round}", tostring(round))))
  end
end

function M.sendRoundReveal(session, targetMaterial)
  local blockName = M.formatMaterialName(targetMaterial)
  for _, handle in ipairs(session.players()) do
    session.messages.sendRaw(handle, (string.gsub(session.config.translation(handle, "messages.round.reveal"), "{block}", blockName)))
  end
end

function M.sendRoundCollapsing(session)
  for _, handle in ipairs(session.players()) do
    session.messages.sendRaw(handle, session.config.translation(handle, "messages.round.collapsing"))
  end
end

function M.sendPowerupCollected(session, collector, powerupType)
  local collectorName = session.player.name(collector)
  for _, handle in ipairs(session.players()) do
    local message = string.gsub(session.config.translation(handle, "messages.powerups.collected"), "{player}", collectorName)
    message = string.gsub(message, "{powerup}", session.config.translation(handle, "powerup_names." .. powerupType) or powerupType)
    session.messages.sendRaw(handle, message)
  end
end

function M.formatMaterialName(material)
  if material == nil then return "Unknown" end
  local name = material:lower():gsub("_", " ")
  return name:sub(1, 1):upper() .. name:sub(2)
end

return M
