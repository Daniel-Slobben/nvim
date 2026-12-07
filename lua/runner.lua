-- ============================================================================
-- Lightweight Split Terminal Runner (Zig AoC, Maven, Vitest/npm)
-- ============================================================================
local M = {}

local term_buf = nil
local term_win = nil

--- Save current file (if it is a modified normal file) and run `cmd` in a
--- reusable bottom split terminal.
---@param cmd string
---@param opts? { cwd?: string, height?: number }
function M.run(cmd, opts)
  opts = opts or {}

  -- Only write when the current buffer is a normal, modified, named file
  if vim.bo.buftype == "" and vim.bo.modifiable and vim.bo.modified and vim.fn.expand("%") ~= "" then
    vim.cmd("write")
  end

  if term_win and vim.api.nvim_win_is_valid(term_win) then
    vim.api.nvim_win_close(term_win, true)
  end
  if term_buf and vim.api.nvim_buf_is_valid(term_buf) then
    vim.api.nvim_buf_delete(term_buf, { force = true })
  end

  local height = opts.height or 14
  vim.cmd("botright " .. height .. "split")
  term_win = vim.api.nvim_get_current_win()

  local full_cmd = cmd
  if opts.cwd and opts.cwd ~= "" then
    full_cmd = "cd " .. vim.fn.shellescape(opts.cwd) .. " && " .. cmd
  end

  vim.cmd("terminal " .. full_cmd)
  term_buf = vim.api.nvim_get_current_buf()
  vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = term_buf, desc = "Close runner" })
  vim.cmd("stopinsert")
end

return M
