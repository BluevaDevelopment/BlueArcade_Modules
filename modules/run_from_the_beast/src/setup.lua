--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local M = {}

local function msg(ctx, key)
  local message = ba.config.translation(ctx.player, "setup_messages." .. key)
  return message or ""
end

local function requirePlayer(ctx)
  if not ctx.isPlayer then
    ctx.reply(ctx.coreConfig.language("admin_commands.errors.must_be_player"))
    return false
  end
  return true
end

local function handleBeastSpawn(ctx)
  if not requirePlayer(ctx) then
    return true
  end

  local action = ctx.args[1]
  if not action or action:lower() ~= "set" then
    ctx.reply(msg(ctx, "usage_beast_spawn"))
    return true
  end

  ctx.data.setLocation("game.beast.spawn", ctx.playerLocation)
  ctx.data.save()

  ctx.reply(msg(ctx, "beast_spawn_set"))
  return true
end

local function handleBeastZone(ctx)
  if not requirePlayer(ctx) then
    return true
  end

  local action = ctx.args[1]
  if not action or action:lower() ~= "set" then
    ctx.reply(msg(ctx, "usage_beast_zone"))
    return true
  end

  if not ctx.selection.hasCompleteSelection() then
    ctx.reply(msg(ctx, "must_use_stick"))
    return true
  end

  local pos1 = ctx.selection.getPosition1()
  local pos2 = ctx.selection.getPosition2()

  ctx.data.setRegionBounds("game.beast_cage.bounds", pos1, pos2)
  ctx.data.saveRegionBlocks("game.beast_cage.blocks", pos1, pos2)
  ctx.data.save()

  local x = math.floor(math.abs(pos2.x - pos1.x)) + 1
  local y = math.floor(math.abs(pos2.y - pos1.y)) + 1
  local z = math.floor(math.abs(pos2.z - pos1.z)) + 1
  local blocks = x * y * z

  local message = msg(ctx, "beast_zone_set")
    :gsub("{blocks}", tostring(blocks))
    :gsub("{x}", tostring(x))
    :gsub("{y}", tostring(y))
    :gsub("{z}", tostring(z))
  ctx.reply((message))
  return true
end

local function validate(ctx)
  local valid = ctx.data.has("game.beast.spawn.x") and ctx.data.has("game.beast_cage.bounds.min.x")
  if not valid and ctx.player ~= nil then
    ctx.reply((msg(ctx, "not_configured"):gsub("{arena_id}", tostring(ctx.arenaId))))
  end
  return valid
end

local function completeSet()
  return { "set" }
end

function M.register()
  ba.setup.validate(validate)
  ba.setup.fallback(function(ctx)
    if ctx.argCount < 1 then
      ctx.reply(msg(ctx, "usage"))
    else
      ctx.reply(ctx.coreConfig.language("admin_commands.errors.unknown_subcommand"))
    end
  end)
  ba.setup.tabComplete("beastspawn", completeSet)
  ba.setup.tabComplete("beastzone", completeSet)

  ba.setup.on("beastspawn", handleBeastSpawn)
  ba.setup.on("beastzone", handleBeastZone)

  ba.setup.status("beastspawn", function(ctx)
    return ctx.data.has("game.beast.spawn.x")
  end, "Set the beast spawn location.")

  ba.setup.status("beastzone", function(ctx)
    return ctx.data.has("game.beast_cage.bounds.min.x") and ctx.data.has("game.beast_cage.bounds.max.x")
  end, "Select the beast cage region.")
end

return M
