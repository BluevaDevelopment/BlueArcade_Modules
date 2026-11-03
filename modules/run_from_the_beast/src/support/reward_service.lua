--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local M = {}

local function executeRewardCommands(session, targets, commands, role, beastName)
  if #commands == 0 or #targets == 0 then
    return
  end

  for _, target in ipairs(targets) do
    for _, command in ipairs(commands) do
      local processed = command
        :gsub("{player}", session.player.name(target))
        :gsub("{team}", role)
        :gsub("{beast}", beastName)
      session.player.runConsoleCommand(processed)
    end
  end
end

function M.distributeTeamRewards(session, beastWon, beast, runnerWinners)
  if not session.config.getBooleanFrom("rewards.yml", "rewards.enabled", true) then
    return
  end

  local beastName = beast and session.player.name(beast) or "-"

  local beastRewards = session.config.getStringListFrom("rewards.yml", "rewards.beast_win")
  local runnerRewards = session.config.getStringListFrom("rewards.yml", "rewards.runners_win")
  local participationRewards = session.config.getStringListFrom("rewards.yml", "rewards.participation")

  if beastWon and beast then
    executeRewardCommands(session, { beast }, beastRewards, "Beast", beastName)
  elseif not beastWon and runnerWinners and #runnerWinners > 0 then
    executeRewardCommands(session, runnerWinners, runnerRewards, "Runners", beastName)
  end

  executeRewardCommands(session, session.players(), participationRewards, "Participation", beastName)
end

return M
