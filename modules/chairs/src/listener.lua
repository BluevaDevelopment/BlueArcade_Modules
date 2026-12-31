--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local M = {}

function M.register()
  -- Hunger never drops in this game.
  ba.events.on("player_food_level_change", function(session, e)
    if session.isPlaying(e.player) and e.newLevel < e.level then e:cancel() end
  end)

  ba.events.on("block_place", function(session, e)
    if session.isPlaying(e.player) then e:cancel() end
  end, { priority = "NORMAL", ignoreCancelled = true })

  ba.events.on("player_damage", function(session, e)
    if session.isPlaying(e.player) then e:cancel() end
  end)

  ba.events.on("player_damage_by_entity", function(session, e)
    if e.damager ~= nil and session.isPlaying(e.damager) then e:cancel() end
  end)

  ba.events.on("entity_damage", function(session, e)
    local state = session.state
    if state ~= nil and state.activeSeats ~= nil and state.activeSeats[e.entity] then e.cancel() end
  end)

  ba.events.on("player_attack_entity", function(session, e)
    if session.isPlaying(e.attacker) then e:cancel() end
  end)
end

return M
