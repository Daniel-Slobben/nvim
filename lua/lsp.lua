-- ============================================================================
-- Native Neovim 0.11 LSP Configuration (ZLS)
-- ============================================================================

-- Diagnostics display
vim.diagnostic.config({
  virtual_text = true,
  severity_sort = true,
  float = { border = "rounded", source = true },
})

-- Share blink.cmp completion capabilities with all LSP servers
local ok_blink, blink = pcall(require, "blink.cmp")
if ok_blink then
  vim.lsp.config("*", {
    capabilities = blink.get_lsp_capabilities(),
  })
end

-- Zig Language Server (zls)
vim.lsp.config("zls", {
  cmd = { "zls" },
  filetypes = { "zig", "zir" },
  root_markers = { "build.zig", "zls.json", ".git" },
  settings = {
    zls = {
      enable_build_on_save = true,
      semantic_tokens = "partial",
      inlay_hints_show_variable_type_hints = true,
      inlay_hints_show_struct_literal_field_type = true,
      inlay_hints_show_parameter_name = true,
      inlay_hints_show_builtin = true,
    },
  },
})

vim.lsp.enable("zls")

-- Keymaps & format-on-save when an LSP attaches to a buffer
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true }),
  callback = function(event)
    local client = vim.lsp.get_client_by_id(event.data.client_id)
    local buf = event.buf

    local function map(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = "LSP: " .. desc })
    end

    -- Navigation (IntelliJ equivalents in comments)
    map("n", "gd", vim.lsp.buf.definition, "Go to definition (Cmd+B)")
    map("n", "gD", vim.lsp.buf.declaration, "Go to declaration")
    map("n", "gi", vim.lsp.buf.implementation, "Go to implementation")
    map("n", "gr", "<cmd>Telescope lsp_references<CR>", "Find references (Alt+F7)")
    map("n", "K", vim.lsp.buf.hover, "Hover docs")

    -- Refactoring & Actions
    map("n", "<leader>rn", vim.lsp.buf.rename, "Rename symbol (Shift+F6)")
    map({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, "Code action (Alt+Enter)")
    map("n", "<leader>cf", function()
      vim.lsp.buf.format({ bufnr = buf, id = client and client.id or nil })
    end, "Format buffer")

    -- Diagnostics
    map("n", "<leader>d", vim.diagnostic.open_float, "Show diagnostic popup")

    -- Inlay hints (toggleable; great for seeing inferred Zig types)
    if client and client:supports_method("textDocument/inlayHint") then
      vim.lsp.inlay_hint.enable(true, { bufnr = buf })
      map("n", "<leader>ch", function()
        local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = buf })
        vim.lsp.inlay_hint.enable(not enabled, { bufnr = buf })
      end, "Toggle inlay hints")
    end

    -- Format on save via LSP (runs zig fmt through ZLS)
    if client and client:supports_method("textDocument/formatting") then
      local fmt_group = vim.api.nvim_create_augroup("LspFormatOnSave_" .. buf, { clear = true })
      vim.api.nvim_create_autocmd("BufWritePre", {
        group = fmt_group,
        buffer = buf,
        callback = function()
          vim.lsp.buf.format({ bufnr = buf, id = client.id, timeout_ms = 2000 })
        end,
      })
    end
  end,
})
