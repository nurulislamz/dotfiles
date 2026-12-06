vim.g.mapleader = " "
vim.g.maplocalleader = " "

local opt = vim.opt
opt.number = true
opt.relativenumber = true
opt.tabstop = 4
opt.shiftwidth = 4
opt.softtabstop = 4
opt.expandtab = true
opt.smartindent = true
opt.ignorecase = true
opt.smartcase = true
opt.wildignorecase = true
opt.wildoptions = { "pum", "tagfile", "fuzzy" }
opt.wildmode = "longest:full,full"
opt.mouse = "a"
opt.undofile = true
opt.swapfile = false
opt.signcolumn = "yes"
opt.cursorline = true
opt.showmode = false
opt.splitright = true
opt.splitbelow = true
opt.scrolloff = 8
opt.confirm = true
opt.autowriteall = true
opt.autoread = true
opt.sessionoptions:remove("buffers")
opt.updatetime = 300
opt.timeoutlen = 500
-- Keep the cursor on the cell the insert bar was on. Vim steps one left on
-- <Esc> (Caps Lock). onemore is what lets that cell sit past the end of the line.
opt.virtualedit = "onemore"
local insert_bar_col
vim.api.nvim_create_autocmd("InsertLeavePre", {
    callback = function()
        insert_bar_col = vim.fn.col(".")
    end,
})
vim.api.nvim_create_autocmd("InsertLeave", {
    callback = function()
        local want = insert_bar_col
        insert_bar_col = nil
        if want and vim.fn.col(".") < want then
            vim.api.nvim_win_set_cursor(0, { vim.fn.line("."), want - 1 })
        end
    end,
})
opt.conceallevel = 2
opt.inccommand = "split"
if vim.fn.has("nvim-0.11") == 1 then
    opt.tabclose = "uselast"
    opt.winborder = "rounded"
end

-- Markdown options (recommended by Markview: nowrap ensures wide tables render)
vim.api.nvim_create_autocmd("FileType", {
    pattern = "markdown",
    callback = function()
        vim.opt_local.wrap = false
    end,
})
