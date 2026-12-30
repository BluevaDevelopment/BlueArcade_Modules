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

return M
