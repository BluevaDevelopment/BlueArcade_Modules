local M = {}

local PACK = "https://github.com/BluevaDevelopment/NBSsongs/archive/refs/heads/master.zip"
local ARCHIVE = "cache/music.zip"
local busy = false

-- Downloads the music pack while the music folder is empty.
function M.fetch()
  if busy or not ba.files or #ba.files.list("music") > 0 then return end
  local url = ba.config.getString("music.download_url") or PACK
  if url == "" then return end
  busy = true
  ba.http.download(url, ARCHIVE, function(ok, problem)
    if not ok then
      busy = false
      if problem ~= "permission" then ba.log.warn("Could not download the music pack: " .. tostring(problem)) end
      return
    end
    ba.files.unzip(ARCHIVE, "music", { flatten = true, extension = ".nbs" }, function()
      ba.files.delete(ARCHIVE)
      busy = false
    end)
  end)
end

return M
