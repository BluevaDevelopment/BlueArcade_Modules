--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]
local lootService = require("support.loot_service")
local gameManager = require("game_manager")
local stormService = require("support.storm_service")
local voteService = require("support.vote_service")

local M = {}

local function handleExplosion(session, e)
  if e.cancelled or session.phase() ~= "PLAYING" then
    return
  end

  local breakOnlyPlaced = session.config.getBoolean("block_rules.break_only_player_placed", false)
  for i = e.blockCount, 1, -1 do
    local blockLoc = e.blockLocationAt(i)
    if blockLoc and session.isInsideBounds(blockLoc) then
      local x, y, z = math.floor(blockLoc.x), math.floor(blockLoc.y), math.floor(blockLoc.z)
      local survives = true
      if breakOnlyPlaced then
        if gameManager.isPlayerPlacedBlock(session, x, y, z) then
          gameManager.untrackPlacedBlock(session, x, y, z)
        else
          e.removeBlock(blockLoc)
          survives = false
        end
      end

      if survives then
        local blockType = session.world.blockTypeAt(x, y, z)
        if lootService.isChestMaterial(blockType) and lootService.handleChestBreak(session, nil, x, y, z, blockType) then
          e.removeBlock(blockLoc)
        end
      end
    end
  end
end

function M.register()
  ba.events.on("player_command", function(session, e)
    local message = e.message
    if not message or message == "" then return end
    local trimmed = message:match("^%s*(.-)%s*$")
    local prefix = "/skywarsvote"
    if trimmed:lower():sub(1, #prefix) ~= prefix then return end
    e:cancel()
    local rest = message:sub(2):match("^%s*(.-)%s*$")
    local parts = {}
    for word in rest:gmatch("%S+") do parts[#parts + 1] = word end
    local args = {}
    for i = 2, #parts do args[#args + 1] = parts[i] end
    voteService.handleVoteAction(e.player, args)
  end)

  ba.events.on("player_move", function(session, e)
    if not session.isPlaying(e.player) then
      return
    end
    if session.phase() ~= "PLAYING" then
      return
    end
    if not session.isInsideBounds(e.to) then
      gameManager.handleNonCombatDeath(session, e.player)
    end
  end, { priority = "NORMAL" })

  ba.events.on("player_interact", function(session, e)
    if e.hand ~= "HAND" then
      return
    end
    if not e.clickedBlockLocation or not lootService.isChestMaterial(e.clickedBlockType) then
      return
    end
    if not session.isPlaying(e.player) then
      return
    end
    if session.phase() ~= "PLAYING" then
      e:cancel()
      return
    end

    local loc = e.clickedBlockLocation
    lootService.handleChestLoot(session, e.player, math.floor(loc.x), math.floor(loc.y), math.floor(loc.z), e.clickedBlockType)
  end, { priority = "HIGHEST", ignoreCancelled = true })

  ba.events.on("block_break", function(session, e)
    if not session.isPlaying(e.player) then
      return
    end
    if session.phase() ~= "PLAYING" then
      e:cancel()
      return
    end
    if not session.isInsideBounds(e.location) then
      e:cancel()
      return
    end

    local x, y, z = math.floor(e.location.x), math.floor(e.location.y), math.floor(e.location.z)

    if session.config.getBoolean("block_rules.break_only_player_placed", false)
        and not gameManager.isPlayerPlacedBlock(session, x, y, z) then
      e:cancel()
      return
    end

    if lootService.isChestMaterial(e.blockType) then
      if lootService.handleChestBreak(session, e.player, x, y, z, e.blockType) then
        e:cancel()
        return
      end
    end

    gameManager.untrackPlacedBlock(session, x, y, z)
  end, { priority = "HIGHEST", ignoreCancelled = true })

  ba.events.on("block_place", function(session, e)
    if not session.isPlaying(e.player) then
      return
    end
    if session.phase() ~= "PLAYING" then
      e:cancel()
      return
    end
    if not session.isInsideBounds(e.location) then
      e:cancel()
      return
    end
    gameManager.trackPlacedBlock(session, math.floor(e.location.x), math.floor(e.location.y), math.floor(e.location.z))
  end, { priority = "HIGHEST", ignoreCancelled = true })

  ba.events.on("player_damage_by_entity_final", function(session, e)
    if e.cancelled or not session.isPlaying(e.target) then
      return
    end
    if session.phase() ~= "PLAYING" then
      e:cancel()
      return
    end
    if not e.damager or not session.isPlaying(e.damager) then
      e:cancel()
      return
    end

    if session.teams.isEnabled() then
      local attackerTeam = session.teams.forPlayer(e.damager)
      local targetTeam = session.teams.forPlayer(e.target)
      if attackerTeam and targetTeam and attackerTeam.id:lower() == targetTeam.id:lower() then
        e:cancel()
        return
      end
    end

    gameManager.recordHit(session, e.target, e.damager)

    local finalHealth = session.player.health(e.target) - e.finalDamage
    if finalHealth > 0 then
      return
    end

    e:cancel()
    gameManager.handleKill(session, e.damager, e.target)
  end)

  ba.events.on("player_damage", function(session, e)
    if e.byEntity then
      return
    end
    if not session.isPlaying(e.player) then
      return
    end
    if session.phase() ~= "PLAYING" then
      e:cancel()
      return
    end

    if stormService.isStormDamage(session, e.player, e.cause) then
      session.stats.add(e.player, "storm_damage_taken", math.max(1, math.floor(e.finalDamage + 0.5)))
    end

    if e.cause == "FALL" and session.state.fallProtectionUntil[e.player] and os.clock() <= session.state.fallProtectionUntil[e.player] then
      e:cancel()
      return
    end

    local finalHealth = session.player.health(e.player) - e.finalDamage
    if finalHealth > 0 then
      return
    end

    e:cancel()
    gameManager.handleNonCombatDeath(session, e.player)
  end)

  ba.events.on("entity_explode", handleExplosion, { priority = "HIGHEST", ignoreCancelled = true })
  ba.events.on("block_explode", handleExplosion, { priority = "HIGHEST", ignoreCancelled = true })

  ba.events.on("player_quit", function(session, e)
    local arenaId = ba.playerUtil.getArena(e.player)
    if not arenaId and session then
      arenaId = session.arenaId
    end
    if arenaId then
      voteService.clearWaitingVote(arenaId, e.player)
    end
    if session then
      voteService.clearActiveVote(session, e.player)
    end
  end)
end

return M
