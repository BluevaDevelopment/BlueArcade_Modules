--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local gameManager = require("game_manager")

local M = {}

local function isSpectator(session, handle)
  for _, spectator in ipairs(session.spectators()) do
    if spectator == handle then return true end
  end
  return false
end

function M.register()
  -- Hunger never drops in this game.
  ba.events.on("player_food_level_change", function(session, e)
    if session.isPlaying(e.player) and e.newLevel < e.level then e:cancel() end
  end)

  -- No COUNTDOWN teleport-back branch here - legacy's freezePlayersOnCountdown() hardcodes false,
  -- so that guard was dead code, not ported.
  ba.events.on("player_move", function(session, e)
    if not session.isPlaying(e.player) then return end
    if isSpectator(session, e.player) then return end

    if session.phase() ~= "PLAYING" then
      if not session.isInsideBounds(e.to) then
        local spawn = session.arena.randomSpawn()
        if spawn ~= nil then
          session.player.teleport(e.player, spawn)
        end
      end
      return
    end

    if gameManager.shouldEliminate(session, e.to) then
      gameManager.handlePlayerElimination(session, e.player)
      return
    end

    -- Block-change gate only wraps handlePlayerStep, matching legacy's hasChangedBlock placement -
    -- elimination/bounds checks above run on every move.
    local sameBlock = math.floor(e.from.x) == math.floor(e.to.x)
        and math.floor(e.from.y) == math.floor(e.to.y)
        and math.floor(e.from.z) == math.floor(e.to.z)
    if not sameBlock then
      gameManager.handlePlayerStep(session, e.player, e.to)
    end
  end, { priority = "NORMAL" })

  ba.events.on("player_damage", function(session, e)
    if not session.isPlaying(e.player) then return end
    if e.cause == "FALL" then
      e:cancel()
      return
    end
    if session.phase() ~= "PLAYING" then return end
    if session.player.health(e.player) - e.finalDamage > 0 then return end
    e:cancel()
    gameManager.handlePlayerElimination(session, e.player)
  end)
end

return M
