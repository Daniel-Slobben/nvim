local has_nerd_font = vim.g.have_nerd_font ~= false

return {
  -- Colorscheme
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    config = function()
      require("catppuccin").setup({
        flavour = "latte",
      })
      vim.cmd.colorscheme("catppuccin")
    end,
  },

  -- File explorer (IntelliJ-style sidebar)
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = {
      "nvim-lua/plenary.nvim",
      { "nvim-tree/nvim-web-devicons", enabled = has_nerd_font },
      "MunifTanjim/nui.nvim",
    },
    keys = {
      { "<leader>e", "<cmd>Neotree toggle reveal<CR>", desc = "Toggle file explorer" },
    },
    opts = {
      default_component_configs = not has_nerd_font and {
        indent = {
          with_expanders = false,
        },
        icon = {
          folder_closed = "▸",
          folder_open = "▾",
          folder_empty = "▹",
          default = "·",
        },
        modified = {
          symbol = "[+]",
        },
        git_status = {
          symbols = {
            added = "+",
            modified = "~",
            deleted = "x",
            renamed = "->",
            untracked = "?",
            ignored = "/",
            unstaged = "U",
            staged = "S",
            conflict = "!",
          },
        },
      } or {},
      filesystem = {
        follow_current_file = { enabled = true },
        filtered_items = {
          hide_dotfiles = false,
          hide_gitignored = false,
          never_show = { ".git", "node_modules" },
        },
      },
      window = {
        width = 32,
      },
    },
  },

  -- Fuzzy finder (files, grep, symbols, diagnostics)
  {
    "nvim-telescope/telescope.nvim",
    dependencies = {
      "nvim-lua/plenary.nvim",
      {
        "nvim-telescope/telescope-fzf-native.nvim",
        build = "make",
        cond = function()
          return vim.fn.executable("make") == 1 and vim.fn.executable("gcc") == 1
        end,
      },
    },
    keys = {
      { "<leader>ff", "<cmd>Telescope find_files<CR>", desc = "Find files" },
      { "<leader>fg", "<cmd>Telescope live_grep<CR>", desc = "Live grep" },
      { "<leader>fb", "<cmd>Telescope buffers<CR>", desc = "Open buffers" },
      { "<leader>fs", "<cmd>Telescope lsp_document_symbols<CR>", desc = "Document symbols" },
      { "<leader>fd", "<cmd>Telescope diagnostics<CR>", desc = "Diagnostics" },
      { "<leader>fh", "<cmd>Telescope help_tags<CR>", desc = "Help tags" },
    },
    config = function()
      local telescope = require("telescope")
      telescope.setup({
        defaults = {
          file_ignore_patterns = {
            "node_modules/",
            "target/",
            "build/",
            "dist/",
            "%.zig%-cache/",
            "zig%-out/",
            "%.git/",
          },
        },
      })
      pcall(telescope.load_extension, "fzf")
    end,
  },

  -- Syntax highlighting via Treesitter (master branch for Neovim 0.11 compatibility)
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "master",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      require("nvim-treesitter.configs").setup({
        ensure_installed = {
          -- Backend (Java Spring Boot)
          "java",
          "xml",
          "yaml",
          "properties",
          "sql",
          -- Frontend (Vue + TypeScript)
          "vue",
          "typescript",
          "javascript",
          "html",
          "css",
          "scss",
          "json",
          -- Personal / Config
          "zig",
          "lua",
          "markdown",
          "markdown_inline",
          "vim",
          "vimdoc",
        },
        auto_install = true,
        highlight = { enable = true },
        -- Disabled: Treesitter's experimental indent often drops <CR> to column 0
        -- in Java/Vue; Neovim's built-in filetype indent handles Java/Vue/TS/Zig cleanly.
        indent = { enable = false },
      })
    end,
  },

  -- Package manager for LSP servers, formatters, and debug adapters (:Mason)
  {
    "mason-org/mason.nvim",
    opts = {
      ui = {
        icons = {
          package_installed = "✓",
          package_pending = "➜",
          package_uninstalled = "✗",
        },
      },
    },
  },

  -- Auto-install required LSPs, formatters & Java test/debug adapters via Mason
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    dependencies = { "mason-org/mason.nvim" },
    opts = {
      ensure_installed = {
        -- Vue / TypeScript / ESLint / Prettier
        "vtsls",
        "vue-language-server",
        "eslint-lsp",
        "prettier",
        -- Java Spring Boot + JUnit + Debugging
        "jdtls",
        "java-debug-adapter",
        "java-test",
      },
      run_on_start = true,
    },
  },

  -- Maintained Neovim 0.11 LSP server definitions (vue_ls v3 bridge, eslint, vtsls, etc.)
  {
    "neovim/nvim-lspconfig",
  },

  -- Java LSP + JUnit test runner + refactoring (lazy-loaded only on .java files)
  {
    "mfussenegger/nvim-jdtls",
    ft = "java",
  },

  -- Unified formatting on save (Prettier for Vue/TS, LSP fallback for Java & Zig)
  {
    "stevearc/conform.nvim",
    event = { "BufWritePre" },
    cmd = { "ConformInfo" },
    opts = {
      formatters_by_ft = {
        vue = { "prettier" },
        typescript = { "prettier" },
        javascript = { "prettier" },
        typescriptreact = { "prettier" },
        javascriptreact = { "prettier" },
        css = { "prettier" },
        scss = { "prettier" },
        html = { "prettier" },
        json = { "prettier" },
        jsonc = { "prettier" },
        yaml = { "prettier" },
      },
      format_on_save = {
        timeout_ms = 2000,
        lsp_format = "fallback",
      },
    },
  },

  -- Debugger & UI (used by nvim-jdtls for Java breakpoints & JUnit test runs)
  {
    "rcarriga/nvim-dap-ui",
    dependencies = {
      "mfussenegger/nvim-dap",
      "nvim-neotest/nvim-nio",
    },
    keys = {
      { "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "Debug: toggle breakpoint" },
      {
        "<leader>dB",
        function()
          require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: "))
        end,
        desc = "Debug: conditional breakpoint",
      },
      { "<leader>dc", function() require("dap").continue() end, desc = "Debug: continue / start" },
      { "<leader>do", function() require("dap").step_over() end, desc = "Debug: step over (F8)" },
      { "<leader>di", function() require("dap").step_into() end, desc = "Debug: step into (F7)" },
      { "<leader>dO", function() require("dap").step_out() end, desc = "Debug: step out (Shift+F8)" },
      { "<leader>dt", function() require("dap").terminate() end, desc = "Debug: terminate" },
      { "<leader>du", function() require("dapui").toggle() end, desc = "Debug: toggle UI" },
      { "<leader>de", function() require("dapui").eval() end, mode = { "n", "v" }, desc = "Debug: eval expression" },
    },
    config = function()
      local dap = require("dap")
      local dapui = require("dapui")

      dapui.setup()

      dap.listeners.after.event_initialized["dapui_config"] = function()
        dapui.open()
      end
      dap.listeners.before.event_terminated["dapui_config"] = function()
        dapui.close()
      end
      dap.listeners.before.event_exited["dapui_config"] = function()
        dapui.close()
      end
    end,
  },

  -- Auto-close brackets & quotes + smart <Enter> block expansion
  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    opts = {
      check_ts = true,
    },
  },

  -- Auto-completion & signature help
  {
    "saghen/blink.cmp",
    version = "1.*",
    opts = {
      -- "super-tab": Tab accepts completion, Up/Down or C-n/C-p navigate, C-space opens menu.
      -- Prefer Enter to accept (like IntelliJ)? Change preset to "enter".
      keymap = { preset = "super-tab" },
      appearance = { nerd_font_variant = "mono" },
      completion = {
        documentation = { auto_show = true, auto_show_delay_ms = 200 },
      },
      signature = { enabled = true },
      sources = {
        default = { "lsp", "path", "buffer" },
      },
    },
  },

  -- Keybind cheat sheet popup (press <leader> and wait)
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      spec = {
        { "<leader>c", group = "Code / LSP" },
        { "<leader>d", group = "Debug (DAP)" },
        { "<leader>f", group = "Find (Telescope)" },
        { "<leader>g", group = "Git" },
        { "<leader>j", group = "Java / Maven" },
        { "<leader>r", group = "Refactor" },
        { "<leader>t", group = "Test" },
        { "<leader>z", group = "Zig build & test" },
      },
    },
  },

  -- Git signs in the gutter + hunk actions
  {
    "lewis6991/gitsigns.nvim",
    opts = {
      on_attach = function(bufnr)
        local gs = require("gitsigns")
        local function map(mode, lhs, rhs, desc)
          vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = "Git: " .. desc })
        end

        map("n", "]h", function() gs.nav_hunk("next") end, "Next hunk")
        map("n", "[h", function() gs.nav_hunk("prev") end, "Previous hunk")
        map("n", "<leader>gp", gs.preview_hunk, "Preview hunk")
        map("n", "<leader>gs", gs.stage_hunk, "Stage hunk")
        map("n", "<leader>gr", gs.reset_hunk, "Reset hunk")
        map("n", "<leader>gb", function() gs.blame_line({ full = true }) end, "Blame line")
      end,
    },
  },

  -- Clean statusline
  {
    "nvim-lualine/lualine.nvim",
    dependencies = {
      { "nvim-tree/nvim-web-devicons", enabled = has_nerd_font },
    },
    opts = {
      options = {
        theme = "auto",
        icons_enabled = has_nerd_font,
        component_separators = has_nerd_font and { left = "", right = "" } or { left = "|", right = "|" },
        section_separators = has_nerd_font and { left = "", right = "" } or { left = "", right = "" },
      },
    },
  },
}
