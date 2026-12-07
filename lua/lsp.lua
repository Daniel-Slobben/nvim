-- ============================================================================
-- Native Neovim 0.11 LSP Configuration (Vue, TypeScript, ESLint, Zig)
-- Note: Java (jdtls) is configured in ftplugin/java.lua so it only loads for .java
-- ============================================================================

-- Diagnostics display
vim.diagnostic.config({
  virtual_text = true,
  severity_sort = true,
  float = { border = "rounded", source = true },
})

-- Remove Neovim 0.11's default `gr*` mappings so `gr` (Find references) fires
-- immediately without waiting for `timeoutlen`.
for _, lhs in ipairs({ "grn", "gra", "grr", "gri", "grt" }) do
  pcall(vim.keymap.del, "n", lhs)
end

-- Share blink.cmp completion capabilities with all native LSP servers
local ok_blink, blink = pcall(require, "blink.cmp")
if ok_blink then
  vim.lsp.config("*", {
    capabilities = blink.get_lsp_capabilities(),
  })
end

-- ----------------------------------------------------------------------------
-- Vue 3 + TypeScript (Hybrid Mode: vtsls + vue_ls v3 + eslint)
-- ----------------------------------------------------------------------------
local vue_language_server_path = vim.fn.stdpath("data")
  .. "/mason/packages/vue-language-server/node_modules/@vue/language-server"

vim.lsp.config("vtsls", {
  filetypes = { "typescript", "javascript", "javascriptreact", "typescriptreact", "vue" },
  settings = {
    complete_function_calls = true,
    vtsls = {
      enableMoveToFileCodeAction = true,
      autoUseWorkspaceTsdk = true,
      tsserver = {
        globalPlugins = {
          {
            name = "@vue/typescript-plugin",
            location = vue_language_server_path,
            languages = { "vue" },
            configNamespace = "typescript",
            enableForWorkspaceTypeScriptVersions = true,
          },
        },
      },
    },
    typescript = {
      updateImportsOnFileMove = { enabled = "always" },
      inlayHints = {
        enumMemberValues = { enabled = true },
        functionLikeReturnTypes = { enabled = true },
        parameterNames = { enabled = "literals" },
        parameterTypes = { enabled = true },
        propertyDeclarationTypes = { enabled = true },
        variableTypes = { enabled = false },
      },
    },
  },
})

-- vue_ls inherits nvim-lspconfig's v3 `tsserver/request` bridge automatically
vim.lsp.config("vue_ls", {
  filetypes = { "vue" },
})

vim.lsp.enable({ "vtsls", "vue_ls", "eslint" })

-- ----------------------------------------------------------------------------
-- Zig Language Server (only enabled when zls is installed, e.g. on Mac)
-- ----------------------------------------------------------------------------
if vim.fn.executable("zls") == 1 then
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
end

-- ----------------------------------------------------------------------------
-- Shared LSP Keymaps (applies to Vue, TS, ESLint, Zig, and Java/jdtls)
-- ----------------------------------------------------------------------------
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true }),
  callback = function(event)
    local client = vim.lsp.get_client_by_id(event.data.client_id)
    local buf = event.buf

    local function map(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = "LSP: " .. desc })
    end

    -- Navigation (IntelliJ equivalents in comments)
    map("n", "gd", vim.lsp.buf.definition, "Go to definition (Cmd/Ctrl+B)")
    map("n", "gD", vim.lsp.buf.declaration, "Go to declaration")
    map("n", "gi", vim.lsp.buf.implementation, "Go to implementation")
    map("n", "gr", "<cmd>Telescope lsp_references<CR>", "Find references (Alt+F7)")
    map("n", "K", vim.lsp.buf.hover, "Hover docs")

    -- Refactoring & Actions
    map("n", "<leader>rn", vim.lsp.buf.rename, "Rename symbol (Shift+F6)")
    map("n", "<S-F6>", vim.lsp.buf.rename, "Rename symbol (Shift+F6)")
    map({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, "Code action (Alt+Enter)")
    map("n", "<leader>cf", function()
      local ok_conform, conform = pcall(require, "conform")
      if ok_conform then
        conform.format({ bufnr = buf, async = true, lsp_format = "fallback" })
      else
        vim.lsp.buf.format({ bufnr = buf, id = client and client.id or nil })
      end
    end, "Format buffer")

    -- Diagnostics
    map("n", "<leader>cd", vim.diagnostic.open_float, "Show diagnostic popup")

    -- Inlay hints (toggleable)
    if client and client:supports_method("textDocument/inlayHint") then
      vim.lsp.inlay_hint.enable(true, { bufnr = buf })
      map("n", "<leader>ch", function()
        local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = buf })
        vim.lsp.inlay_hint.enable(not enabled, { bufnr = buf })
      end, "Toggle inlay hints")
    end
  end,
})
