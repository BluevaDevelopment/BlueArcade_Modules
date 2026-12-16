--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local M = {}

function M.openChestClone(session, handle, x, y, z)
  if not session.world.containerContentsAt(x, y, z) then
    return false
  end
  return session.player.openContainerCopy(handle, x, y, z, "<dark_gray>Chest</dark_gray>", true)
end

return M
