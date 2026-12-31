--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local gameManager = require("game_manager")

local M = {}

local function isInsideFinishLine(session, location)
  local finishMin = session.dataAccess.getGameLocation("game.finish_line.bounds.min")
  local finishMax = session.dataAccess.getGameLocation("game.finish_line.bounds.max")
  if finishMin == nil or finishMax == nil then return false end

  return location.x >= math.min(finishMin.x, finishMax.x) and location.x <= math.max(finishMin.x, finishMax.x)
      and location.y >= math.min(finishMin.y, finishMax.y) and location.y <= math.max(finishMin.y, finishMax.y)
      and location.z >= math.min(finishMin.z, finishMax.z) and location.z <= math.max(finishMin.z, finishMax.z)
end

function M.register()
  -- Hunger never drops in this game.
  ba.events.on("player_food_level_change", function(session, e)
    if session.isPlaying(e.player) and e.newLevel < e.level then e:cancel() end
  end)

  ba.events.on("player_move", function(session, e)
    if not session.isPlaying(e.player) then return end

    local sameBlock = math.floor(e.from.x) == math.floor(e.to.x)
        and math.floor(e.from.y) == math.floor(e.to.y)
        and math.floor(e.from.z) == math.floor(e.to.z)
    if sameBlock then return end

    if session.phase() == "COUNTDOWN" then
      session.player.teleport(e.player, e.from)
      return
    end

    if not session.isInsideBounds(e.to) then
      gameManager.handlePlayerOutOfBounds(session, e.player, false)
      return
    end

    local deathBlockName = session.dataAccess.getGameDataString("basic.death_block")
    local deathBlock = "BARRIER"
    if deathBlockName ~= nil and ba.material.exists(deathBlockName) then deathBlock = string.upper(deathBlockName) end
    local blockBelowType = session.world.blockTypeAt(math.floor(e.to.x), math.floor(e.to.y - 1), math.floor(e.to.z))
    if blockBelowType == deathBlock then
      gameManager.handlePlayerOutOfBounds(session, e.player, true)
      return
    end

    if isInsideFinishLine(session, e.to) then
      gameManager.handleFinishLineCross(session, e.player)
    end
  end, { priority = "NORMAL" })

  -- Mines are pressure plates: stepping on one fires player_interact with action == "PHYSICAL".
  ba.events.on("player_interact", function(session, e)
    if e.action ~= "PHYSICAL" then return end
    if e.clickedBlockType == nil then return end
    if not session.isPlaying(e.player) then return end
    if session.phase() ~= "PLAYING" then return end
    if not gameManager.isMineMaterial(session, e.clickedBlockType) then return end

    e:cancel()
    local loc = e.clickedBlockLocation
    session.world.setBlockType(loc.x, loc.y, loc.z, "AIR")
    gameManager.removeMineLocation(session, loc.x, loc.y, loc.z)
    gameManager.handleMineTrigger(session, e.player, loc)
  end)

  ba.events.on("player_damage", function(session, e)
    if session.isPlaying(e.player) then e:cancel() end
  end, { priority = "NORMAL" })
end

return M
