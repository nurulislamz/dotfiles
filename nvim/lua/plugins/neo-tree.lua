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
        ["<C-p>"] = { "toggle_preview", config = { use_float = true, use_snacks_image = true } },
        ["<C-l>"] = "focus_preview",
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
