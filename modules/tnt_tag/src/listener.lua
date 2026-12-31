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
    if not session.isInsideBounds(e.to) then
      session.respawnPlayer(e.player)
    end
  end, { priority = "NORMAL" })

  ba.events.on("block_break", function(session, e)
    if session.isPlaying(e.player) then e:cancel() end
  end, { priority = "HIGHEST", ignoreCancelled = true })

  ba.events.on("block_place", function(session, e)
    if session.isPlaying(e.player) then e:cancel() end
  end, { priority = "HIGHEST", ignoreCancelled = true })

  ba.events.on("player_damage_by_entity_final", function(session, e)
    if not session.isPlaying(e.target) then return end

    if session.phase() ~= "PLAYING" then
      e:cancel()
      return
    end

    if e.damager == nil or not session.isPlaying(e.damager) then
      e:cancel()
      return
    end

    if not gameManager.playerCanTag(session, e.damager) then
      e:cancel()
      return
    end

    gameManager.passTNT(session, e.damager, e.target)
    e:allow()
    e.setDamage(0)
  end)

  ba.events.on("player_damage", function(session, e)
    if not session.isPlaying(e.player) then return end
    if e.byEntity then return end
    e:cancel()
  end)
end

return M
