--  ____  _               _                      _
-- | __ )| |_   _  ___   / \   _ __ ___ __ _  __| | ___
-- |  _ \| | | | |/ _ \ / _ \ | '__/ __/ _` |/ _` |/ _ \
-- | |_) | | |_| |  __// ___ \| | | (_| (_| | (_| |  __/
-- |____/|_|\__,_|\___/_/   \_|_|  \___\__,_|\__,_|\___|
--
-- [!] Arcade by Blueva | https://blueva.net/store/blue-arcade [!]

local M = {}

local function centerLocation(loc)
  return {
    x = math.floor(loc.x) + 0.5,
    y = loc.y,
    z = math.floor(loc.z) + 0.5,
    yaw = loc.yaw,
    pitch = loc.pitch,
  }
end

local function isAir(materialName)
  return materialName == "AIR" or materialName == "CAVE_AIR" or materialName == "VOID_AIR"
end

local function calculatePlotCenter(min, max)
  return {
    x = (min.x + max.x) / 2.0,
    y = math.min(min.y, max.y) + 1.0,
    z = (min.z + max.z) / 2.0,
  }
end

local function readLocationFallback(session, path)
  local data = session.dataAccess
  local x, y, z = data.getGameDataNumber(path .. ".x"), data.getGameDataNumber(path .. ".y"), data.getGameDataNumber(path .. ".z")
  if not (x and y and z) then
    return nil
  end
  return {
    x = x, y = y, z = z,
    yaw = data.getGameDataNumber(path .. ".yaw") or 0,
    pitch = data.getGameDataNumber(path .. ".pitch") or 0,
  }
end

local function truncatedHalf(sum)
  if sum < 0 then
    return -((-sum) // 2)
  end
  return sum // 2
end

function M.loadPlot(session)
  local min = session.dataAccess.getGameLocation("game.plot.bounds.min")
  local max = session.dataAccess.getGameLocation("game.plot.bounds.max")
  if not min or not max then
    min = readLocationFallback(session, "game.plot.bounds.min")
    max = readLocationFallback(session, "game.plot.bounds.max")
  end

  if not min or not max then
    return
  end

  local floorName = session.dataAccess.getGameDataString("game.plot.floor")
  local floorMaterial = floorName and string.upper(floorName) or "GRASS_BLOCK"
  if not ba.material.exists(floorMaterial) then
    floorMaterial = "GRASS_BLOCK"
  end

  local spawn = session.dataAccess.getGameLocation("game.plot.spawn")
    or readLocationFallback(session, "game.plot.spawn")
  if not spawn then
    spawn = calculatePlotCenter(min, max)
  end

  session.state.plot = { min = min, max = max, floorMaterial = floorMaterial, spawn = spawn, points = 0 }
end

function M.assignPlayersToPlot(session)
  local plot = session.state.plot
  if not plot then
    return
  end
  for _, handle in ipairs(session.players()) do
    session.state.playerPlotSpawn[handle] = plot.spawn
    session.state.playerPlot[handle] = plot
  end
end

function M.regeneratePlotFloor(session, plot)
  plot = plot or session.state.plot
  if not plot then
    return
  end
  local minX, maxX = math.floor(math.min(plot.min.x, plot.max.x)), math.floor(math.max(plot.min.x, plot.max.x))
  local minY = math.floor(math.min(plot.min.y, plot.max.y))
  local minZ, maxZ = math.floor(math.min(plot.min.z, plot.max.z)), math.floor(math.max(plot.min.z, plot.max.z))
  for x = minX, maxX do
    for z = minZ, maxZ do
      session.world.setBlockType(x, minY, z, plot.floorMaterial)
    end
  end
end

function M.clearPlot(session)
  local plot = session.state.plot
  if not plot then
    return
  end
  local minX, maxX = math.floor(math.min(plot.min.x, plot.max.x)), math.floor(math.max(plot.min.x, plot.max.x))
  local minY, maxY = math.floor(math.min(plot.min.y, plot.max.y)), math.floor(math.max(plot.min.y, plot.max.y))
  local minZ, maxZ = math.floor(math.min(plot.min.z, plot.max.z)), math.floor(math.max(plot.min.z, plot.max.z))
  for x = minX, maxX do
    for y = minY, maxY do
      for z = minZ, maxZ do
        session.world.setBlockType(x, y, z, "AIR")
      end
    end
  end
end

function M.teleportToPlot(session, handle)
  if not session.player.isOnline(handle) then
    return
  end
  local spawn = session.state.playerPlotSpawn[handle]
  if not spawn then
    return
  end
  session.player.teleport(handle, centerLocation(spawn))
end

function M.findSafeTeleport(session, plot)
  if not plot then
    return nil
  end
  local centerX = truncatedHalf(math.floor(plot.min.x) + math.floor(plot.max.x))
  local centerZ = truncatedHalf(math.floor(plot.min.z) + math.floor(plot.max.z))
  local minY = math.floor(math.min(plot.min.y, plot.max.y))
  local maxY = math.floor(math.max(plot.min.y, plot.max.y))

  for y = minY + 1, maxY - 1 do
    local current = session.world.blockTypeAt(centerX, y, centerZ)
    local above = session.world.blockTypeAt(centerX, y + 1, centerZ)
    if isAir(current) and isAir(above) then
      return { x = centerX + 0.5, y = y, z = centerZ + 0.5 }
    end
  end

  return { x = centerX + 0.5, y = minY + 1.0, z = centerZ + 0.5 }
end

return M
