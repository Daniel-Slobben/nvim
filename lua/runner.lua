-- ============================================================================
-- Lightweight Split Terminal Runner (Zig AoC, Maven, Spring Boot, Vitest/npm)
-- Supports named slots (e.g. "spring" stays running even when running tests).
-- ============================================================================
local M = {}

---@type table<string, { buf: integer?, win: integer? }>
local slots = {}

local function get_slot(name)
  name = name or "default"
  if not slots[name] then
    slots[name] = { buf = nil, win = nil }
  end
  return slots[name]
end

--- Save current file (if it is a modified normal file) and run `cmd` in a
--- reusable bottom split terminal.
---@param cmd string
---@param opts? { cwd?: string, height?: number, name?: string }
function M.run(cmd, opts)
  opts = opts or {}
  local slot = get_slot(opts.name)

  -- Only write when the current buffer is a normal, modified, named file
  if vim.bo.buftype == "" and vim.bo.modifiable and vim.bo.modified and vim.fn.expand("%") ~= "" then
    vim.cmd("write")
  end

  if slot.win and vim.api.nvim_win_is_valid(slot.win) then
    vim.api.nvim_win_close(slot.win, true)
  end
  if slot.buf and vim.api.nvim_buf_is_valid(slot.buf) then
    vim.api.nvim_buf_delete(slot.buf, { force = true })
  end

  local height = opts.height or 14
  vim.cmd("botright " .. height .. "split")
  slot.win = vim.api.nvim_get_current_win()

  local full_cmd = cmd
  if opts.cwd and opts.cwd ~= "" then
    full_cmd = "cd " .. vim.fn.shellescape(opts.cwd) .. " && " .. cmd
  end

  vim.cmd("terminal " .. full_cmd)
  slot.buf = vim.api.nvim_get_current_buf()
  vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = slot.buf, desc = "Hide runner window" })
  vim.cmd("stopinsert")
end

--- Show or hide an existing named runner split without stopping the process.
---@param name? string
---@param height? number
function M.toggle(name, height)
  local slot = get_slot(name)
  if slot.win and vim.api.nvim_win_is_valid(slot.win) then
    vim.api.nvim_win_close(slot.win, true)
    slot.win = nil
    return
  end
  if slot.buf and vim.api.nvim_buf_is_valid(slot.buf) then
    vim.cmd("botright " .. (height or 14) .. "split")
    slot.win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_buf(slot.win, slot.buf)
    vim.cmd("normal! G")
  else
    vim.notify("No active runner for '" .. (name or "default") .. "'.", vim.log.levels.INFO)
  end
end

--- Stop and clean up a named runner process.
---@param name? string
function M.stop(name)
  local slot = get_slot(name)
  if slot.win and vim.api.nvim_win_is_valid(slot.win) then
    vim.api.nvim_win_close(slot.win, true)
  end
  if slot.buf and vim.api.nvim_buf_is_valid(slot.buf) then
    vim.api.nvim_buf_delete(slot.buf, { force = true })
    vim.notify("Stopped runner '" .. (name or "default") .. "'.", vim.log.levels.INFO)
  else
    vim.notify("No active runner for '" .. (name or "default") .. "'.", vim.log.levels.INFO)
  end
  slot.win = nil
  slot.buf = nil
end

return M
