-- Replaces leetcode.nvim's cookie prompt: reads the LeetCode session from Chrome (macOS).
-- Chrome encrypts cookies with AES-128-CBC, keyed by PBKDF2-SHA1 of the "Chrome Safe Storage" Keychain password.
-- shortcut: Chrome on macOS only, leetcode.com only; add other browsers/domains when needed.
local ffi = require("ffi")

pcall(
  ffi.cdef,
  [[
  int CCKeyDerivationPBKDF(uint32_t alg, const char *pass, size_t pass_len, const char *salt,
    size_t salt_len, uint32_t prf, unsigned rounds, uint8_t *key, size_t key_len);
  int CCCrypt(uint32_t op, uint32_t alg, uint32_t opts, const char *key, size_t key_len,
    const char *iv, const char *in, size_t in_len, uint8_t *out, size_t out_size, size_t *out_len);
]]
)

local M = {}

local root = vim.uv.os_homedir() .. "/Library/Application Support/Google/Chrome/"
local sql = "select value from meta where key = 'version';"
  .. "select name, value, hex(substr(encrypted_value, 4)) from cookies"
  .. " where host_key in ('leetcode.com', '.leetcode.com') and name in ('csrftoken', 'LEETCODE_SESSION')"

---@param hex string
local function unhex(hex)
  return (hex:gsub("..", function(h)
    return string.char(tonumber(h, 16))
  end))
end

---@return string|nil key, string|nil err
local function keychain_key()
  local pass = vim.trim(vim.fn.system({ "security", "find-generic-password", "-w", "-s", "Chrome Safe Storage" }))
  if vim.v.shell_error ~= 0 then
    return nil, "Could not read 'Chrome Safe Storage' from the Keychain (click Allow on the prompt)"
  end
  local key = ffi.new("uint8_t[16]")
  if ffi.C.CCKeyDerivationPBKDF(2, pass, #pass, "saltysalt", 9, 1, 1003, key, 16) ~= 0 then
    return nil, "Key derivation failed"
  end
  return ffi.string(key, 16)
end

---@param data string ciphertext without the "v10" prefix
---@param key string
local function decrypt(data, key)
  local out, len = ffi.new("uint8_t[?]", #data), ffi.new("size_t[1]")
  local rc = ffi.C.CCCrypt(1, 0, 1, key, 16, (" "):rep(16), data, #data, out, #data, len)
  return rc == 0 and ffi.string(out, len[0]) or nil
end

---Rows of { name, value, encrypted_hex } from a copy of the store, since Chrome keeps it locked.
---@param db string
---@return string[][]|nil rows, string|nil err
local function query(db)
  local tmp = vim.fn.tempname()
  vim.uv.fs_copyfile(db, tmp)
  vim.uv.fs_copyfile(db .. "-wal", tmp .. "-wal")
  local out = vim.fn.systemlist({ "sqlite3", "-separator", "\t", tmp, sql })
  local failed = vim.v.shell_error ~= 0
  vim.fn.delete(tmp)
  vim.fn.delete(tmp .. "-wal")
  if failed then
    return nil, "sqlite3 failed on " .. db .. ": " .. table.concat(out, " ")
  end
  return vim.tbl_map(function(row)
    return vim.split(row, "\t")
  end, out)
end

---Chrome profile stores, most recently used first.
local function stores()
  local list = vim.list_extend(vim.fn.glob(root .. "*/Network/Cookies", false, true), vim.fn.glob(root .. "*/Cookies", false, true))
  table.sort(list, function(a, b)
    return vim.fn.getftime(a) > vim.fn.getftime(b)
  end)
  return list
end

---@return string|nil cookie "csrftoken=...; LEETCODE_SESSION=...", string|nil err
function M.get()
  local dbs = stores()
  if #dbs == 0 then
    return nil, "No Chrome profile found at " .. root
  end

  local key, first_err
  for _, db in ipairs(dbs) do
    local rows, qerr = query(db)
    if not rows then
      first_err = first_err or qerr
    else
      local version = tonumber((table.remove(rows, 1) or {})[1]) or 0
      local found = {}
      for _, row in ipairs(rows) do
        local value = row[2]
        if value == "" and row[3] and row[3] ~= "" then
          if not key then
            local kerr
            key, kerr = keychain_key()
            if not key then
              return nil, kerr
            end
          end
          -- since Chrome's cookie db version 24 the plaintext is prefixed with sha256(host_key)
          value = (decrypt(unhex(row[3]), key) or ""):sub(version >= 24 and 33 or 1)
        end
        if value ~= "" then
          found[row[1]] = value
        end
      end
      if found.csrftoken and found.LEETCODE_SESSION then
        return ("csrftoken=%s; LEETCODE_SESSION=%s"):format(found.csrftoken, found.LEETCODE_SESSION)
      end
    end
  end
  return nil, first_err
    or "Not logged in to leetcode.com in Chrome. Log in at https://leetcode.com/accounts/login/ in Chrome, then try again"
end

---Make every leetcode.nvim cookie entry point (sign-in button, `:Leet cookie update`, re-login on expiry) use Chrome.
function M.setup()
  local cmd = require("leetcode.command")
  local log = require("leetcode.logger")

  ---@param cb? function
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
