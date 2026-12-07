# Neovim Config (Vue + Java Spring Boot / Zig AoC)

Lightweight Neovim 0.11+ config designed to run smoothly on a resource-constrained **RHEL 9 VDI** alongside Docker, while staying portable to macOS.

## VDI Setup (2 lines)

```bash
git clone https://github.com/Daniel-Slobben/nvim.git ~/.config/nvim
bash ~/.config/nvim/scripts/install-vdi.sh
```

Then reload your shell (`source ~/.bashrc`) and run `nvim`:
- `lazy.nvim` installs plugins automatically.
- `mason-tool-installer` installs `vtsls`, `vue-language-server`, `eslint-lsp`, `prettier`, `jdtls`, `java-debug-adapter`, and `java-test`.
- Open `:Mason` to watch progress on first run, and `:checkhealth` to verify everything.

## Machine / Work Overrides (`lua/local.lua`)

Copy `lua/local.lua.example` to `lua/local.lua` (gitignored) for VDI-specific settings:
- **No Nerd Font in VDI terminal**: `vim.g.have_nerd_font = false`
- **Adjust Java LSP memory**: `vim.g.jdtls_xmx = "1G"` (default `1G`; bump to `2G` if needed)
- **Company Java formatter**: see below

### Company IntelliJ Code Style `.xml` Formatting

`jdtls` formats Java on save natively using **Eclipse formatter XML**, which is fast and lightweight on a VDI.

**Recommended (one-time 30s export from IntelliJ):**
1. Open IntelliJ → **Settings → Editor → Code Style → Java**.
2. Click the gear icon next to *Scheme* → **Export → Eclipse XML Profile** (save as e.g. `~/work/company-eclipse-style.xml`).
3. Point `lua/local.lua` at it:
   ```lua
   vim.g.java_formatter_xml = vim.fn.expand("~/work/company-eclipse-style.xml")
   ```

*(Alternatively, if you must run IntelliJ's raw Code Style XML directly without exporting, set `vim.g.idea_bin` and `vim.g.idea_formatter_xml` in `lua/local.lua` and run `:JavaFormatIdea` manually.)*

## Keybind Cheat Sheet (Leader = `Space`)

Press `<Space>` and pause to open the `which-key` popup at any time.

### Navigation & Search
| Key | Action | IntelliJ Equivalent |
| --- | --- | --- |
| `<leader>e` | Toggle file explorer (Neo-tree) | `Alt+1` |
| `<leader>ff` | Find files | `Cmd/Ctrl+Shift+N` |
| `<leader>fg` | Live grep across repo | `Cmd/Ctrl+Shift+F` |
| `<leader>fb` | Open buffers | `Cmd/Ctrl+E` |
| `<leader>fs` | Document symbols | `Cmd/Ctrl+F12` |
| `<leader>fd` | Project diagnostics | Problems view |
| `gd` | Go to definition | `Cmd/Ctrl+B` |
| `gi` | Go to implementation | `Cmd/Ctrl+Alt+B` |
| `gr` | Find references | `Alt+F7` |
| `K` | Hover docs | `Ctrl+Q` / `F1` |

### Refactoring & Code Actions
| Key | Action | IntelliJ Equivalent |
| --- | --- | --- |
| `<leader>rn` or `Shift+F6` | Rename symbol across files | `Shift+F6` |
| `<leader>ca` | Code actions / quick fixes | `Alt+Enter` |
| `<leader>cf` | Format buffer | `Cmd/Ctrl+Alt+L` |
| `<leader>cd` | Diagnostic float popup | Hover error |
| `<leader>ch` | Toggle inlay hints | Inlay hints |
| `<leader>jo` | Java: organize imports | `Ctrl+Alt+O` |
| `<leader>jv` / `jc` / `jm` | Java: extract var / const / method | `Ctrl+Alt+V/C/M` |

### Spring Boot, Testing & Debugging
| Key | Action |
| --- | --- |
| `<leader>jr` | Run / restart Spring Boot (`local` profile) |
| `<leader>jl` | Toggle Spring Boot log window (keeps app running) |
| `<leader>jx` | Stop Spring Boot |
| `<leader>tn` | Java: run/debug nearest `@Test` method (JUnit) |
| `<leader>tf` | Run tests in current file (Java JUnit class / Vue Vitest) |
| `<leader>ts` | Run full test suite (Maven `test` / frontend `npm test`) |
| `<leader>db` / `dB` | Toggle breakpoint / conditional breakpoint |
| `<leader>dc` | Debug: start Spring Boot (`local` profile) or continue |
| `<leader>do` / `di` / `dO` | Step over (`F8`) / step into (`F7`) / step out (`Shift+F8`) |
| `<leader>du` / `de` / `dt` | Toggle DAP UI / eval expression / terminate |

### Git & Zig
| Key | Action |
| --- | --- |
| `]h` / `[h` | Next / previous git hunk |
| `<leader>gp` / `gb` / `gs` / `gr` | Preview hunk / blame line / stage / reset hunk |
| `<leader>zr` / `zt` / `zf` | Zig: `build run` / `build test` / `test` current file |
