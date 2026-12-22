local M = {}

function M.get()
  local str = vim.trim((vim.fn.getreg("+") or ""):gsub("\r", ""))
  if str == "" then
    return nil, "Clipboard is empty. Click the LeetCode Cookie extension in Chrome, then try again"
  end
  local _, perr = require("leetcode.cache.cookie").parse(str)
  if perr then
    return nil, "Clipboard has no LeetCode cookie (" .. perr .. "). Log in at leetcode.com and click the extension"
  end
  return str
end

function M.setup()
  local cmd = require("leetcode.command")
  local log = require("leetcode.logger")

  local function update(cb)
    local str, err = M.get()
    err = err or str and require("leetcode.cache.cookie").set(str)
    if err then
      log.error("Sign-in failed: " .. err)
    else
      log.info("Sign-in successful")
      cmd.start_user_session()
    end
    pcall(cb, not err)
  end

  cmd.cookie_prompt = update
  cmd.commands.cookie.update[1] = update
end

return M
