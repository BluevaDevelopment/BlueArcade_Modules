--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local M = {}

local arenaFallingBlocks = {}

function M.spawnFallingShard(session, location, source)
  local handle = session.world.spawnFallingBlockFrom(location, source)
  if handle == nil then return end

  session.entities.setFallingBlockFlags(handle, false, false)

  local horizontalRandomness = session.state.settings.fallingHorizontalRandomness
  local downwardVelocity = session.state.settings.fallingDownwardVelocity
  local horizontalX = (math.random() * 2 - 1) * horizontalRandomness
  local horizontalZ = (math.random() * 2 - 1) * horizontalRandomness
  session.entities.setVelocity(handle, horizontalX, -downwardVelocity, horizontalZ)

  session.state.fallingBlocks[handle] = true
  arenaFallingBlocks[session.arenaId] = session.state.fallingBlocks
  session.scheduler.runLater("arena_" .. session.arenaId .. "_red_alert_falling_" .. handle, function()
    if session.entities.isValid(handle) then
      session.entities.remove(handle)
    end
    session.state.fallingBlocks[handle] = nil
  end, 40)
end

function M.cleanupArena(session)
  local stale = arenaFallingBlocks[session.arenaId]
  arenaFallingBlocks[session.arenaId] = nil
  for handle in pairs(stale or {}) do
    if session.entities.isValid(handle) then
      session.entities.remove(handle)
    end
  end
end

function M.cleanupAll(session)
  arenaFallingBlocks[session.arenaId] = nil
  for handle in pairs(session.state.fallingBlocks) do
    if session.entities.isValid(handle) then
      session.entities.remove(handle)
    end
  end
  session.state.fallingBlocks = {}
end

return M
