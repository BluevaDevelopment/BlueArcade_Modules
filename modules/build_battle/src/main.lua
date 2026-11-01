--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

-- Mirrors legacy BuildBattleModule.java; its store.yml has no categories and legacy never calls StoreAPI here, so there is nothing to register.
local gameManager = require("game_manager")
local listener = require("listener")
local setup = require("setup")
local voteService = require("support.vote_service")
local plotService = require("support.plot_service")
local optionsService = require("support.options_service")
local bannerService = require("support.banner_service")
local particleService = require("support.particle_service")
local headsService = require("support.heads_service")

local M = {}

listener.register()
setup.register()
optionsService.wire(bannerService, particleService, headsService)

function M.onLoad()
  ba.stats.define("wins", ba.config.translation(nil, "stats.labels.wins"), ba.config.translation(nil, "stats.descriptions.wins"))
  ba.stats.define("games_played", ba.config.translation(nil, "stats.labels.games_played"), ba.config.translation(nil, "stats.descriptions.games_played"))
  ba.stats.define("points_total", ba.config.translation(nil, "stats.labels.points_total"), ba.config.translation(nil, "stats.descriptions.points_total"))
  ba.stats.define("points_highest", ba.config.translation(nil, "stats.labels.points_highest"), ba.config.translation(nil, "stats.descriptions.points_highest"))

  ba.achievements.register("achievements.yml")

  ba.vote.register(
    ba.config.getString("menus.vote.item") or "CRAFTING_TABLE",
    ba.config.translation(nil, "vote_menu.name"),
    ba.config.translationList(nil, "vote_menu.lore")
  )

  voteService.registerWaitingItem()
  voteService.registerClickHandler()

  ba.menu.onAction(function(playerHandle, payload)
    if not playerHandle or not payload or not payload:match("%S") then
      return false
    end
    local args = {}
    for word in payload:gmatch("%S+") do
      args[#args + 1] = word
    end

    local session = ba.session.forPlayer(playerHandle)
    if optionsService.handleModuleAction(session, playerHandle, args, plotService) then
      return true
    end
    return voteService.handleVoteAction(playerHandle, args)
  end)

  ba.menu.onOpenById(function(playerHandle, menuId)
    if not menuId then
      return false
    end
    local lower = menuId:lower()
    if lower:sub(1, 8) == "options_" or lower:sub(1, 21) == "build_battle_options_" then
      return optionsService.openMenuById(ba.session.forPlayer(playerHandle), playerHandle, menuId)
    end
    return voteService.handleVoteCommandWithoutContext(playerHandle, { "menu", "theme" })
  end)
end

function M.onStart(session)
  gameManager.startGame(session)
end

function M.onCountdownTick(session, secondsLeft)
  gameManager.handleCountdownTick(session, secondsLeft)
end

function M.onCountdownFinish(session)
  gameManager.handleCountdownFinish(session)
end

function M.freezePlayersOnCountdown()
  return false
end

function M.onGameStart(session)
  gameManager.beginPlaying(session)
end

function M.onEnd(session, result)
  gameManager.finishGame(session)
end

-- Mirrors legacy BuildBattleGame.shutdown(): per active arena, cancel tasks and reset world/player state; gameManager.finishGame already does exactly that (no stats/messages of its own), so it's reused directly.
function M.onDisable()
  for _, session in ipairs(ba.session.all()) do
    gameManager.shutdown(session)
  end
end

function M.getCustomPlaceholders(session, handle)
  return gameManager.getCustomPlaceholders(session, handle)
end

return M
