-- ============================================================================
-- Neovim 0.11+ Config (Vue + Java Spring Boot / Zig AoC)
-- ============================================================================

-- Leader keys (must be set before loading plugins)
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Default to Nerd Font icons (override to false in lua/local.lua if unavailable)
vim.g.have_nerd_font = true

-- Disable Neovim's built-in zig.vim auto-format & quickfix popup on save;
-- we use ZLS formatting on save via conform.nvim instead.
vim.g.zig_fmt_autosave = 0
vim.g.zig_fmt_parse_errors = 0

-- Load optional untracked machine/work overrides (see lua/local.lua.example)
pcall(require, "local")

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

-- Indentation (4 spaces default for Java & Zig; 2 spaces set per-filetype below)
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
-- Per-Filetype Indentation (2 spaces for web / config / Lua files)
-- ----------------------------------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("UserIndentSettings", { clear = true }),
  pattern = {
    "lua",
    "vue",
    "typescript",
    "javascript",
    "typescriptreact",
    "javascriptreact",
    "html",
    "css",
    "scss",
    "json",
    "jsonc",
    "yaml",
    "xml",
    "markdown",
  },
  callback = function()
    vim.opt_local.tabstop = 2
    vim.opt_local.shiftwidth = 2
    vim.opt_local.softtabstop = 2
  end,
})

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

-- Terminal mode: double Esc exits to normal mode
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })

-- ----------------------------------------------------------------------------
-- Zig Quick Run / Test Helpers (AoC workflow)
-- ----------------------------------------------------------------------------
local runner = require("runner")

map("n", "<leader>zr", function()
  runner.run("zig build run")
end, { desc = "Zig: build & run" })

map("n", "<leader>zt", function()
  runner.run("zig build test")
end, { desc = "Zig: build & test" })

map("n", "<leader>zf", function()
  runner.run("zig test " .. vim.fn.shellescape(vim.fn.expand("%:p")))
end, { desc = "Zig: test current file" })

-- Spring Boot runner log toggle & stop (works from any buffer, including Vue)
map("n", "<leader>jl", function()
  runner.toggle("spring", 16)
end, { desc = "Java: toggle Spring Boot logs" })

map("n", "<leader>jx", function()
  runner.stop("spring")
end, { desc = "Java: stop Spring Boot" })

-- ----------------------------------------------------------------------------
-- Frontend (Vue / TS) Test Helpers (Vitest / npm)
-- ----------------------------------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("UserFrontendTests", { clear = true }),
  pattern = { "vue", "typescript", "javascript", "typescriptreact", "javascriptreact" },
  callback = function(event)
    local buf = event.buf

    local function frontend_root()
      local pkg = vim.fs.find("package.json", {
        path = vim.fs.dirname(vim.api.nvim_buf_get_name(buf)),
        upward = true,
      })[1]
      return pkg and vim.fs.dirname(pkg) or vim.fn.getcwd()
    end

    map("n", "<leader>tf", function()
      local file = vim.api.nvim_buf_get_name(buf)
      runner.run("npx vitest run " .. vim.fn.shellescape(file), { cwd = frontend_root() })
    end, { buffer = buf, desc = "Test: current file (vitest)" })

    map("n", "<leader>ts", function()
      runner.run("npm test -- --run", { cwd = frontend_root() })
    end, { buffer = buf, desc = "Test: full frontend suite" })
  end,
})

-- Highlight on yank
vim.api.nvim_create_autocmd("TextYankPost", {
  group = vim.api.nvim_create_augroup("UserHighlightYank", { clear = true }),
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

-- Native Neovim 0.11 LSP setup (Vue, TS, ESLint, Zig)
require("lsp")
