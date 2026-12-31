--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local gameManager = require("game_manager")
local checkpointService = require("support.checkpoint_service")
local armoryService = require("support.armory_service")

local zapperService = require("support.zapper_service")

local M = {}

local function deathBlockName(session)
  local name = session.dataAccess.getGameDataString("basic.death_block")
  if name == nil or not ba.material.exists(name) then return "BARRIER" end
  return name:upper()
end

function M.register()
  -- Hunger never drops in this game.
  ba.events.on("player_food_level_change", function(session, e)
    if session.isPlaying(e.player) and e.newLevel < e.level then e:cancel() end
  end)

  ba.events.on("block_break", function(session, e)
    if session.isPlaying(e.player) then
      e:cancel()
    end
  end, { priority = "HIGHEST", ignoreCancelled = true })

  ba.events.on("player_move", function(session, e)
    if not session.isPlaying(e.player) then
      return
    end
    if e.from.x == e.to.x and e.from.y == e.to.y and e.from.z == e.to.z then
      return
    end

    if session.phase() == "COUNTDOWN" then
      e.setTo(e.from)
      return
    end

    if session.phase() == "PLAYING" then
      gameManager.handleShredderTrigger(session, e.player, e.to)
    end

    if not session.isInsideBounds(e.to) then
      gameManager.handleOutOfBounds(session, e.player, false)
      return
    end

    local deathBlock = deathBlockName(session)
    local below = session.world.blockTypeAt(math.floor(e.to.x), math.floor(e.to.y) - 1, math.floor(e.to.z))
    if below == deathBlock then
      gameManager.handleOutOfBounds(session, e.player, true)
    end
  end, { priority = "NORMAL" })

  ba.events.on("player_interact", function(session, e)
    if not session.isPlaying(e.player) then
      return
    end
    local mainHand = e.hand == nil or e.hand == "HAND"

    if mainHand and (e.action == "RIGHT_CLICK_AIR" or e.action == "RIGHT_CLICK_BLOCK")
        and zapperService.fire(session, e.player) then
      e:cancel()
      return
    end

    if (e.action == "RIGHT_CLICK_AIR" or e.action == "RIGHT_CLICK_BLOCK")
        and e.itemTag("rftb_reset_wand") then
      e:cancel()
      gameManager.handleResetWand(session, e.player)
      return
    end

    local itemType = e.itemType()
    if itemType then
      if itemType == checkpointService.getCheckpointSetMaterial(session) then
        e:cancel()
        checkpointService.handleCheckpointSet(session, e.player)
        return
      end
      if itemType == checkpointService.getCheckpointReturnMaterial(session) then
        e:cancel()
        checkpointService.handleCheckpointReturn(session, e.player)
        return
      end
    end

    if e.action == "RIGHT_CLICK_BLOCK" and e.clickedBlockLocation then
      local loc = e.clickedBlockLocation
      local x, y, z = math.floor(loc.x), math.floor(loc.y), math.floor(loc.z)
      if session.world.containerSizeAt(x, y, z) then
        e:cancel()
        armoryService.openArmory(session, e.player, x, y, z)
      end
    end
  end)

  ba.events.on("block_place", function(session, e)
    if not session.isPlaying(e.player) or session.phase() ~= "PLAYING" then
      return
    end
    if e.itemTag("rftb_shredder") then
      gameManager.handleShredderPlaced(session, e)
    end
  end, { priority = "HIGHEST", ignoreCancelled = true })

  ba.events.on("projectile_hit", function(session, e)
    zapperService.hit(session, e)
  end)

  ba.events.on("player_damage_by_entity", function(session, e)
    if not session.isPlaying(e.target) then
      return
    end
    if e.damager and session.isPlaying(e.damager)
        and not gameManager.isBeast(session, e.target) and not gameManager.isBeast(session, e.damager) then
      e:cancel()
      return
    end

    local finalHealth = session.player.health(e.target) - e.finalDamage
    if finalHealth > 0 then
      return
    end

    e:cancel()
    gameManager.handleDamage(session, e.target, e.damager)
  end)

  ba.events.on("player_damage", function(session, e)
    if not session.isPlaying(e.player) then
      return
    end

    if e.byEntity then
      return
    end

    if e.cause == "FALL" then
      e:cancel()
      return
    end

    if e.cause == "VOID" then
      e:cancel()
      gameManager.handleOutOfBounds(session, e.player, false)
      return
    end

    local finalHealth = session.player.health(e.player) - e.finalDamage
    if finalHealth > 0 then
      return
    end

    e:cancel()
    gameManager.handleDamage(session, e.player, nil)
  end, { priority = "NORMAL" })

  ba.events.on("entity_damage", function(session, e)
    if session.state and session.state.beastDisguiseHandle and e.entity == session.state.beastDisguiseHandle then
      e.cancel()
      if e.damager then
        gameManager.handleDisguiseDamage(session, e.damager, e.finalDamage)
      end
    end
  end)

  ba.events.on("player_interact_entity", function(session, e)
    if session.state.beastDisguiseHandle and e.entity == session.state.beastDisguiseHandle then
      e:cancel()
    end
  end)
end

return M
