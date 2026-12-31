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

    if session.phase() ~= "PLAYING" then
      if not session.isInsideBounds(e.to) then
        local spawn = session.arena.randomSpawn()
        if spawn ~= nil then session.player.teleport(e.player, spawn) end
      end
      return
    end

    if gameManager.shouldEliminate(session, e.to) then
      gameManager.handlePlayerElimination(session, e.player)
    end
  end, { priority = "NORMAL" })

  ba.events.on("player_interact", function(session, e)
    if e.action ~= "RIGHT_CLICK_BLOCK" and e.action ~= "LEFT_CLICK_BLOCK" then return end
    if e.clickedBlockLocation == nil then return end
    if not gameManager.isPowerupBlock(session, e.clickedBlockLocation) then return end
    if session.phase() ~= "PLAYING" then return end
    if not session.isPlaying(e.player) then return end

    e:cancel()
    gameManager.handlePowerupPickup(session, e.player, e.clickedBlockLocation)
  end)

  ba.events.on("player_damage_by_entity", function(session, e)
    if e.damager == nil then return end
    e:cancel()
  end)

  ba.events.on("player_damage", function(session, e)
    if e.cause ~= "FALL" then return end
    if session.isPlaying(e.player) then e:cancel() end
  end)

  ba.events.on("block_break", function(session, e)
    if session.isPlaying(e.player) then e:cancel() end
  end, { priority = "HIGHEST", ignoreCancelled = true })

  ba.events.on("block_place", function(session, e)
    if session.isPlaying(e.player) then e:cancel() end
  end, { priority = "HIGHEST", ignoreCancelled = true })
end

return M
