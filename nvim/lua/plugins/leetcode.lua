local leet_arg = "leetcode.nvim"

return {
  {
    "kawre/leetcode.nvim",
    build = ":TSUpdate html",
    dependencies = {
      "nvim-telescope/telescope.nvim",
      "nvim-lua/plenary.nvim",
      "MunifTanjim/nui.nvim",
    },
    lazy = leet_arg ~= vim.fn.argv(0, -1),
    cmd = "Leet",
    init = function()
      vim.cmd([[cnoreabbrev <expr> leet (getcmdtype() == ':' && getcmdline() =~ '^leet') ? 'Leet' : 'leet']])
    end,
    config = function(_, opts)
      -- Cloudflare 403s run/submit on curl's HTTP/2 fingerprint; plugin reports it as "cookie expired" (leetcode.nvim #167, PR #234).
      local curl = require("plenary.curl")
      for _, method in ipairs({ "get", "post", "put" }) do
        local request = curl[method]
        curl[method] = function(url, params)
          params = params or {}
          params.raw = vim.list_extend({ "--http1.1" }, params.raw or {})
          return request(url, params)
        end
      end
      if vim.fn.has("mac") == 1 then
        require("leetcode_chrome").setup()
      elseif vim.fn.has("wsl") == 1 then
        require("leetcode_wsl").setup()
      end
      require("leetcode").setup(opts)
    end,
    opts = {
      arg = leet_arg,
      lang = "python3",
      picker = { provider = "telescope" },
      plugins = {
        non_standalone = true,
      },
      injector = {},
      storage = {
        home = vim.fn.stdpath("data") .. "/leetcode",
        cache = vim.fn.stdpath("cache") .. "/leetcode",
      },
    },
  },
}

