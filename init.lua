-- ============================================================================
-- Neovim 0.11+ Config (Zig / AoC 2026)
-- ============================================================================

-- Leader keys (must be set before loading plugins)
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Disable Neovim's built-in zig.vim auto-format & quickfix popup on save;
-- we use ZLS formatting on save instead (configured in lua/lsp.lua).
vim.g.zig_fmt_autosave = 0
vim.g.zig_fmt_parse_errors = 0

-- ----------------------------------------------------------------------------
-- Core Editor Options
-- ----------------------------------------------------------------------------
local opt = vim.opt

opt.number = true
opt.relativenumber = true
opt.signcolumn = "yes"
opt.cursorline = true
opt.scrolloff = 8
opt.wrap = false

-- Indentation (Zig standard: 4 spaces)
opt.tabstop = 4
opt.shiftwidth = 4
opt.softtabstop = 4
opt.expandtab = true
opt.smartindent = true

-- Search
opt.ignorecase = true
opt.smartcase = true
opt.hlsearch = true
opt.incsearch = true

-- Splits & UI
opt.splitright = true
opt.splitbelow = true
opt.termguicolors = true
opt.updatetime = 250
opt.timeoutlen = 300
opt.completeopt = { "menu", "menuone", "noselect" }

-- Clipboard & Undo
opt.clipboard = "unnamedplus"
opt.undofile = true

-- ----------------------------------------------------------------------------
-- General Keymaps
-- ----------------------------------------------------------------------------
local map = vim.keymap.set

-- Clear search highlight
map("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Clear search highlight" })

-- Window navigation
map("n", "<C-h>", "<C-w>h", { desc = "Move to left window" })
map("n", "<C-j>", "<C-w>j", { desc = "Move to lower window" })
map("n", "<C-k>", "<C-w>k", { desc = "Move to upper window" })
map("n", "<C-l>", "<C-w>l", { desc = "Move to right window" })

-- Stay in visual mode when indenting
map("v", "<", "<gv", { desc = "Indent left" })
map("v", ">", ">gv", { desc = "Indent right" })

-- Quick save
map("n", "<leader>w", "<cmd>write<CR>", { desc = "Save file" })

-- Terminal mode: Esc exits to normal mode
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })

-- ----------------------------------------------------------------------------
-- Zig Quick Run / Test Helpers (AoC workflow)
-- ----------------------------------------------------------------------------
local zig_term_buf = nil
local zig_term_win = nil

local function run_in_split(cmd)
  vim.cmd("write")
  if zig_term_win and vim.api.nvim_win_is_valid(zig_term_win) then
    vim.api.nvim_win_close(zig_term_win, true)
  end
  if zig_term_buf and vim.api.nvim_buf_is_valid(zig_term_buf) then
    vim.api.nvim_buf_delete(zig_term_buf, { force = true })
  end

  vim.cmd("botright 14split")
  zig_term_win = vim.api.nvim_get_current_win()
  vim.cmd("terminal " .. cmd)
  zig_term_buf = vim.api.nvim_get_current_buf()
  vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = zig_term_buf, desc = "Close runner" })
  vim.cmd("stopinsert")
end

map("n", "<leader>zr", function()
  run_in_split("zig build run")
end, { desc = "Zig: build & run" })

map("n", "<leader>zt", function()
  run_in_split("zig build test")
end, { desc = "Zig: build & test" })

map("n", "<leader>zf", function()
  run_in_split("zig test " .. vim.fn.shellescape(vim.fn.expand("%")))
end, { desc = "Zig: test current file" })

-- Highlight on yank
vim.api.nvim_create_autocmd("TextYankPost", {
  callback = function()
    vim.hl.on_yank()
  end,
})

-- ----------------------------------------------------------------------------
-- Bootstrap lazy.nvim
-- ----------------------------------------------------------------------------
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  local out = vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    "https://github.com/folke/lazy.nvim.git",
    lazypath,
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
    }, true, {})
  end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup("plugins", {
  change_detection = { notify = false },
})

-- Native Neovim 0.11 LSP setup (ZLS)
require("lsp")
