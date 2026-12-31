--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local gameManager = require("game_manager")

local M = {}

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

    gameManager.handlePlayerMove(session, e.player, e.from, e.to)
  end, { priority = "NORMAL" })

  ba.events.on("player_damage", function(session, e)
    if e.cause ~= "FALL" then return end
    if session.isPlaying(e.player) then e:cancel() end
  end, { priority = "HIGHEST", ignoreCancelled = true })

  ba.events.on("block_place", function(session, e)
    if session.phase() ~= "PLAYING" then
      e:cancel()
      return
    end

    if not session.isInsideBounds(e.location) then
      e:cancel()
      return
    end

    e:allow()
    gameManager.handleBlockPlaced(session, e.player, e.location)
  end)

  ba.events.on("block_break", function(session, e)
    if session.phase() ~= "PLAYING" then
      e:cancel()
      return
    end

    if gameManager.isPlacedBlock(session, e.location) then
      e:allow()
      gameManager.removePlacedBlock(session, e.location)
      return
    end

    e:cancel()
  end)
end

return M
