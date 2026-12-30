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

local function randomMessage(session, handle, path)
  local messages = session.config.translationList(handle, path)
  if #messages == 0 then return nil end
  return messages[math.random(#messages)]
end

function M.broadcastDeathMessage(session, handle, deathBlock)
  local path = deathBlock and "messages.deaths.death_block" or "messages.deaths.void"
  broadcastRandom(session, path, { player = session.player.name(handle) })
end

function M.broadcastFinish(session, handle, position)
  broadcastRandom(session, "messages.finish.crossed", { player = session.player.name(handle), position = tostring(position) })
end

function M.getMineTriggeredMessage(session, handle)
  return randomMessage(session, handle, "messages.mines.triggered")
end

return M
