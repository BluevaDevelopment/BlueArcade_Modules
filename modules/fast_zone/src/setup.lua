--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local M = {}

function M.register()
  ba.setup.on("finishline", function(ctx)
    if ctx.argCount < 1 then
      ctx.reply(ba.config.translation(ctx.player, "setup_messages.usage_finish_line"))
      return
    end

    if not ctx.isPlayer then
      ctx.reply(ctx.coreConfig.language("admin_commands.errors.must_be_player"))
      return
    end

    local action = string.lower(ctx.args[1])
    if action ~= "set" then
      ctx.reply(ba.config.translation(ctx.player, "setup_messages.usage_finish_line"))
      return
    end

    if not ctx.selection.hasCompleteSelection() then
      ctx.reply(ba.config.translation(ctx.player, "setup_messages.must_use_stick"))
      return
    end

    local pos1 = ctx.selection.getPosition1()
    local pos2 = ctx.selection.getPosition2()

    ctx.data.setRegionBounds("game.finish_line.bounds", pos1, pos2)
    ctx.data.save()

    local x = math.floor(math.abs(pos2.x - pos1.x)) + 1
    local y = math.floor(math.abs(pos2.y - pos1.y)) + 1
    local z = math.floor(math.abs(pos2.z - pos1.z)) + 1
    local blocks = x * y * z

    local message = string.gsub(ba.config.translation(ctx.player, "setup_messages.set_success"), "{blocks}", tostring(blocks))
    message = string.gsub(message, "{x}", tostring(x))
    message = string.gsub(message, "{y}", tostring(y))
    message = string.gsub(message, "{z}", tostring(z))
    ctx.reply(message)
  end)

  local function hasFinishLine(ctx)
    return ctx.data.has("game.finish_line.bounds.min.x") and ctx.data.has("game.finish_line.bounds.max.x")
  end

  ba.setup.status("finishline", hasFinishLine, "Select the finish line region.")

  ba.setup.tabComplete("finishline", function(ctx)
    if ctx.index == 0 then return { "set" } end
    return {}
  end)

  ba.setup.validate(function(ctx)
    local valid = hasFinishLine(ctx)
    if not valid and ctx.player ~= nil then
      local message = string.gsub(ba.config.translation(ctx.player, "setup_messages.not_configured"), "{arena_id}", tostring(ctx.arenaId))
      ctx.reply(message)
    end
    return valid
  end)
end

return M
