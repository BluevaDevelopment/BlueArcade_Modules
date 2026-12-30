--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local M = {}

local function formatCountdownTime(seconds)
  local safe = math.max(0, seconds)
  return string.format("%02d:%02d", math.floor(safe / 60), safe % 60)
end

function M.sendDescription(session)
  for _, handle in ipairs(session.players()) do
    for _, line in ipairs(session.config.translationList(handle, "description")) do
      session.messages.sendRaw(handle, line)
    end
  end
end

function M.sendActionBar(session, handle, placeholders)
  local template = session.coreConfig.language(handle, "action_bar.in_game.global")
  if template then
    local formatted = template
      :gsub("{time}", formatCountdownTime(session.state.timeLeftSeconds))
      :gsub("{round}", tostring(session.currentRound))
      :gsub("{round_max}", tostring(session.maxRounds))
    session.messages.sendActionBar(handle, formatted)
  end
  session.scoreboard.updateModule(handle, placeholders)
end

function M.buildCustomPlaceholders(session, handle, beast, runnersAlive)
  return {
    beast = beast and session.player.name(beast) or "-",
    runners_alive = tostring(runnersAlive),
    release_time = tostring(math.max(session.state.releaseTimeSeconds, 0)),
    checkpoint_uses = tostring(session.state.checkpointUses[handle] or 0),
    time = formatCountdownTime(session.state.timeLeftSeconds),
  }
end

function M.sendBeastTitle(session, beast)
  local title = session.config.translation(beast, "titles.beast.title")
  local subtitle = session.config.translation(beast, "titles.beast.subtitle")
  if (not title or title == "") and (not subtitle or subtitle == "") then
    return
  end
  session.titles.sendRaw(beast, title or "", subtitle or "", 0, 40, 10)
end

local function applyPlaceholders(text, placeholders)
  if not text then
    return text
  end
  for key, value in pairs(placeholders) do
    text = text:gsub("{" .. key .. "}", value)
  end
  return text
end

function M.sendOutcomeMessage(session, multilinePath, fallbackPath, placeholders)
  for _, handle in ipairs(session.players()) do
    local lines = session.config.translationList(handle, multilinePath)
    if #lines > 0 then
      for _, line in ipairs(lines) do
        session.messages.sendRaw(handle, applyPlaceholders(line, placeholders))
      end
    elseif fallbackPath then
      local fallback = session.config.translation(handle, fallbackPath)
      if fallback then
        session.messages.sendRaw(handle, applyPlaceholders(fallback, placeholders))
      end
    end
  end
end

function M.sendVictoryTitles(session, basePath, placeholders)
  for _, handle in ipairs(session.players()) do
    local title = applyPlaceholders(session.config.translation(handle, basePath .. ".title"), placeholders) or ""
    local subtitle = applyPlaceholders(session.config.translation(handle, basePath .. ".subtitle"), placeholders) or ""
    if title ~= "" or subtitle ~= "" then
      session.titles.sendRaw(handle, title, subtitle, 0, 60, 20)
    end
  end
end

function M.showFinalScoreboard(session, path, placeholders)
  for _, handle in ipairs(session.players()) do
    session.scoreboard.showFinalModule(handle, path, placeholders)
  end
end

-- Everyone gets the same entry of the list, each in their own language.
function M.broadcastRandom(session, path, placeholders)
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

function M.broadcastBeastKill(session, victim, beast)
  M.broadcastRandom(session, "messages.deaths.killed_by_beast", {
    victim = session.player.name(victim),
    beast = session.player.name(beast),
  })
end

return M
