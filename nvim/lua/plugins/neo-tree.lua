return {
  "nvim-neo-tree/neo-tree.nvim",
  branch = "v3.x",
  lazy = false,
  dependencies = { "nvim-lua/plenary.nvim", "MunifTanjim/nui.nvim" },
  opts = {
    clipboard = { sync = "global" },
    window = {
      mappings = {
        ["s"] = "none",
        ["y"] = function(state)
          local node = state.tree:get_node()
          if not node or node.type == "message" then
            return
          end
          if not state.clipboard[node.id] then
            require("neo-tree.sources." .. state.name .. ".commands").copy_to_clipboard(state)
          end
          vim.fn.setreg("+", node.path)
          if vim.env.TMUX then
            pcall(vim.fn.system, { "tmux", "load-buffer", "-" }, node.path)
          end
        end,
        ["<C-p>"] = { "toggle_preview", config = { use_float = true, use_snacks_image = true } },
        ["<C-l>"] = function()
          local preview = require("neo-tree.sources.common.preview")
          if preview.is_active() then
            preview.focus()
          else
            vim.cmd("TmuxNavigateRight")
          end
        end,
        ["<C-s>"] = "open_leftabove_vs",
        ["<C-v>"] = "open_split",
        ["<C-CR>"] = "open_tabnew",
      },
    },
    filesystem = {
      -- project.nvim cds to the git root on BufEnter; don't let that reset the tree root
      bind_to_cwd = false,
      use_libuv_file_watcher = true,
      follow_current_file = { enabled = true },
      hijack_netrw_behavior = "open_current",
      window = {
        mappings = {
          ["I"] = "toggle_hidden",
          ["<C-k>"] = "navigate_up",
          ["<S-CR>"] = "set_root",
        },
      },
    },
  },
}
