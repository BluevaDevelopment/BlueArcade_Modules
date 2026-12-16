--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local M = {}

local function setupMessage(ctx, key)
  local msg = ba.config.translation(ctx.player, "setup_messages." .. key)
  return msg or ""
end

local function isNumber(value)
  return value ~= nil and value:match("^[+-]?%d+$") ~= nil
end

local function isNumericId(raw)
  if not raw or raw == "" then
    return false
  end
  if not raw:match("^%d+$") then
    return false
  end
  return tonumber(raw) > 0
end

local function normalizeTeamId(raw)
  if not raw then
    return nil
  end
  local value = raw:lower()
  if isNumericId(value) then
    return value
  end
  return nil
end

local function isExistingTeam(ctx, teamId)
  local teamCount = ctx.data.getInt("teams.count", 0)
  if teamCount <= 0 then
    return false
  end
  for i = 1, teamCount do
    if tostring(i) == teamId then
      return true
    end
  end
  return false
end

local function sendTeamIdRangeMessage(ctx)
  local teamCount = ctx.data.getInt("teams.count", 0)
  local max = teamCount > 0 and tostring(teamCount) or "N"
  ctx.reply(setupMessage(ctx, "team.numeric_ids_only"):gsub("{min}", "1"):gsub("{max}", max))
end

local function handleTeamConfig(ctx)
  if ctx.argCount < 2 then
    ctx.reply(setupMessage(ctx, "team.usage"))
    return
  end

  local setting = ctx.args[1]
  local settingKey = setting:lower()
  if settingKey ~= "count" and settingKey ~= "size" then
    ctx.reply(setupMessage(ctx, "team.usage"))
    return
  end

  local valueRaw = ctx.args[2]
  if not isNumber(valueRaw) then
    ctx.reply(ctx.coreConfig.language("admin_commands.errors.invalid_number"):gsub("{value}", valueRaw or ""))
    return
  end

  local value = tonumber(valueRaw)
  if value <= 0 then
    ctx.reply(setupMessage(ctx, "team.invalid_value"):gsub("{setting}", setting))
    return
  end
  if settingKey == "count" and value < 2 then
    ctx.reply(setupMessage(ctx, "team.invalid_count"))
    return
  end

  local teamCount = ctx.data.getInt("teams.count", 0)
  local teamSize = ctx.data.getInt("teams.size", 0)
  if settingKey == "count" then
    teamCount = value
  else
    teamSize = value
  end

  local maxPlayers = ctx.data.getArenaInt("arena.basic.max_players", 0)
  if teamCount > 0 and teamSize > 0 and maxPlayers > 0 and teamCount * teamSize > maxPlayers then
    ctx.reply(setupMessage(ctx, "team.invalid_limit"):gsub("{max_players}", tostring(maxPlayers)))
    return
  end

  ctx.data.setTeamConfig(teamCount, teamSize)
  ctx.data.save()

  ctx.reply(setupMessage(ctx, "team.success")
    :gsub("{game}", ctx.gameId)
    :gsub("{arena_id}", tostring(ctx.arenaId))
    :gsub("{setting}", setting:lower())
    :gsub("{value}", tostring(value)))
end

local function handleTeamSpawnAdd(ctx)
  local teamCount = ctx.data.getInt("teams.count", 0)
  if teamCount <= 0 then
    ctx.reply(setupMessage(ctx, "team_spawn.teams_not_configured"))
    return
  end

  if not ctx.isPlayer then
    return
  end

  local nextSlot = nil
  for i = 1, teamCount do
    if not ctx.data.has("game.play_area.team_spawns." .. i) then
      nextSlot = i
      break
    end
  end

  if not nextSlot then
    ctx.reply(setupMessage(ctx, "team_spawn.all_slots_filled"):gsub("{count}", tostring(teamCount)))
    return
  end

  ctx.data.setLocation("game.play_area.team_spawns." .. nextSlot, ctx.playerLocation)
  ctx.data.save()

  ctx.reply(setupMessage(ctx, "team_spawn.added")
    :gsub("{slot}", tostring(nextSlot))
    :gsub("{count}", tostring(teamCount)))
end

local function handleTeamSpawnSet(ctx)
  if ctx.argCount < 3 then
    ctx.reply(setupMessage(ctx, "team_spawn.usage_set"))
    return
  end

  local teamCount = ctx.data.getInt("teams.count", 0)
  if teamCount <= 0 then
    ctx.reply(setupMessage(ctx, "team_spawn.teams_not_configured"))
    return
  end

  local teamId = normalizeTeamId(ctx.args[3])
  if not teamId then
    ctx.reply(setupMessage(ctx, "team_spawn.usage_set"))
    sendTeamIdRangeMessage(ctx)
    return
  end
  if not isExistingTeam(ctx, teamId) then
    sendTeamIdRangeMessage(ctx)
    return
  end

  if not ctx.isPlayer then
    return
  end

  ctx.data.setLocation("game.play_area.team_spawns." .. teamId, ctx.playerLocation)
  ctx.data.save()

  ctx.reply(setupMessage(ctx, "team_spawn.set"):gsub("{team}", teamId))
end

local function handleTeamSpawnRemove(ctx)
  if ctx.argCount < 3 then
    ctx.reply(setupMessage(ctx, "team_spawn.usage_remove"))
    return
  end

  local teamCount = ctx.data.getInt("teams.count", 0)
  if teamCount <= 0 then
    ctx.reply(setupMessage(ctx, "team_spawn.teams_not_configured"))
    return
  end

  local teamId = normalizeTeamId(ctx.args[3])
  if not teamId then
    ctx.reply(setupMessage(ctx, "team_spawn.usage_remove"))
    sendTeamIdRangeMessage(ctx)
    return
  end
  if not isExistingTeam(ctx, teamId) then
    sendTeamIdRangeMessage(ctx)
    return
  end

  ctx.data.remove("game.play_area.team_spawns." .. teamId)
  ctx.data.save()

  ctx.reply(setupMessage(ctx, "team_spawn.removed"):gsub("{team}", teamId))
end

local function handleTeamSpawn(ctx)
  local action = ctx.args[2] and ctx.args[2]:lower()
  if action == "add" then
    handleTeamSpawnAdd(ctx)
  elseif action == "set" then
    handleTeamSpawnSet(ctx)
  elseif action == "remove" then
    handleTeamSpawnRemove(ctx)
  else
    ctx.reply(setupMessage(ctx, "team_spawn.usage_add"))
    ctx.reply(setupMessage(ctx, "team_spawn.usage_set"))
    ctx.reply(setupMessage(ctx, "team_spawn.usage_remove"))
  end
end

local function handleTeam(ctx)
  if ctx.args[1] and ctx.args[1]:lower() == "spawn" then
    handleTeamSpawn(ctx)
  else
    handleTeamConfig(ctx)
  end
end

local function handleRegion(ctx)
  if ctx.argCount < 1 then
    ctx.reply(setupMessage(ctx, "region.usage"))
    return
  end

  local action = ctx.args[1]:lower()
  if action == "clear" then
    ctx.data.remove("game.play_area")
    ctx.data.remove("regeneration.regions")
    ctx.data.save()
    ctx.reply(setupMessage(ctx, "region.cleared"))
    return
  end

  if action ~= "set" then
    ctx.reply(setupMessage(ctx, "region.usage"))
    return
  end

  if not ctx.isPlayer then
    return
  end

  if not ctx.selection.hasCompleteSelection() then
    ctx.reply(setupMessage(ctx, "region.must_use_stick"))
    return
  end

  local pos1 = ctx.selection.getPosition1()
  local pos2 = ctx.selection.getPosition2()

  ctx.data.registerRegenerationRegion("game.play_area", pos1, pos2)
  ctx.data.save()

  local x = math.floor(math.abs(pos2.x - pos1.x)) + 1
  local y = math.floor(math.abs(pos2.y - pos1.y)) + 1
  local z = math.floor(math.abs(pos2.z - pos1.z)) + 1
  local blocks = x * y * z

  ctx.reply(setupMessage(ctx, "region.set")
    :gsub("{blocks}", tostring(blocks))
    :gsub("{x}", tostring(x))
    :gsub("{y}", tostring(y))
    :gsub("{z}", tostring(z)))
end

local function completeTeam(ctx)
  if ctx.index == 0 then
    return { "count", "size", "spawn" }
  end
  if ctx.index == 1 and ctx.args[1] and ctx.args[1]:lower() == "spawn" then
    return { "add", "set", "remove" }
  end
  return {}
end

function M.register()
  ba.setup.on("team", handleTeam)
  ba.setup.on("region", handleRegion)

  ba.setup.tabComplete("team", completeTeam)
  ba.setup.tabComplete("region", function(ctx)
    return ctx.index == 0 and { "set", "clear" } or {}
  end)

  ba.setup.status("team", function(ctx)
    return ctx.data.getInt("teams.count", 0) > 0 and ctx.data.getInt("teams.size", 0) > 0
  end, "Set team count and team size.")

  ba.setup.status("region", function(ctx)
    return (ctx.data.has("game.play_area.bounds.min.x") and ctx.data.has("game.play_area.bounds.max.x"))
      or (ctx.data.has("game.region.bounds.min.x") and ctx.data.has("game.region.bounds.max.x"))
  end, "Select the play area region.")
end

return M
