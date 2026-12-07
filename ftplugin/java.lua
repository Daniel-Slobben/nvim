-- ============================================================================
-- Java Spring Boot (Maven + Lombok + JUnit + DAP) via nvim-jdtls
-- Loaded automatically ONLY when opening a .java file (saves RAM on VDI).
-- ============================================================================
local ok_jdtls, jdtls = pcall(require, "jdtls")
if not ok_jdtls then
  return
end

local mason_packages = vim.fn.stdpath("data") .. "/mason/packages"
local jdtls_path = mason_packages .. "/jdtls"
local launcher_jar = vim.fn.glob(jdtls_path .. "/plugins/org.eclipse.equinox.launcher_*.jar")

if launcher_jar == "" then
  vim.notify(
    "jdtls is not installed yet. Wait for :Mason to finish installing jdtls, then reopen the Java file.",
    vim.log.levels.WARN
  )
  return
end

-- Detect platform config folder inside Mason's jdtls package
local function get_jdtls_config_dir()
  local uname = vim.uv.os_uname()
  local is_arm = uname.machine == "arm64" or uname.machine == "aarch64"
  local os_name = vim.fn.has("mac") == 1 and "mac" or (vim.fn.has("win32") == 1 and "win" or "linux")

  if is_arm then
    local arm_dir = jdtls_path .. "/config_" .. os_name .. "_arm"
    if vim.uv.fs_stat(arm_dir) then
      return arm_dir
    end
  end
  return jdtls_path .. "/config_" .. os_name
end

-- Find Maven root first (important in monorepos where backend/ has pom.xml)
local root_dir = require("jdtls.setup").find_root({ "mvnw", "pom.xml", "gradlew", "build.gradle", ".git" })
if not root_dir or root_dir == "" then
  root_dir = vim.fn.getcwd()
end

-- Per-project workspace cache directory
local project_name = vim.fn.fnamemodify(root_dir, ":p:h:t")
local workspace_dir = vim.fn.stdpath("cache") .. "/jdtls/" .. project_name

-- Java binary & VDI-friendly memory cap (both overridable in lua/local.lua)
local java_bin = vim.g.jdtls_java_bin
  or (vim.env.JAVA_HOME and (vim.env.JAVA_HOME .. "/bin/java"))
  or "java"
local jdtls_xmx = vim.g.jdtls_xmx or "1G"

local cmd = {
  java_bin,
  "-Declipse.application=org.eclipse.jdt.ls.core.id1",
  "-Dosgi.bundles.defaultStartLevel=4",
  "-Declipse.product=org.eclipse.jdt.ls.core.product",
  "-Dlog.protocol=true",
  "-Dlog.level=ALL",
  "-Xmx" .. jdtls_xmx,
  "--add-modules=ALL-SYSTEM",
  "--add-opens",
  "java.base/java.util=ALL-UNNAMED",
  "--add-opens",
  "java.base/java.lang=ALL-UNNAMED",
}

-- Inject Mason's bundled Lombok agent so @Getter/@Builder/@Slf4j etc. resolve
local lombok_jar = jdtls_path .. "/lombok.jar"
if vim.uv.fs_stat(lombok_jar) then
  table.insert(cmd, "-javaagent:" .. lombok_jar)
end

vim.list_extend(cmd, {
  "-jar",
  launcher_jar,
  "-configuration",
  get_jdtls_config_dir(),
  "-data",
  workspace_dir,
})

-- Collect java-debug-adapter & java-test OSGi bundles (for JUnit + DAP)
local bundles = {}

local debug_jars = vim.fn.glob(
  mason_packages .. "/java-debug-adapter/extension/server/com.microsoft.java.debug.plugin-*.jar",
  true,
  true
)
vim.list_extend(bundles, debug_jars)

local excluded_test_jars = {
  "com.microsoft.java.test.runner-jar-with-dependencies.jar",
  "jacocoagent.jar",
}
local test_jars = vim.fn.glob(mason_packages .. "/java-test/extension/server/*.jar", true, true)
for _, jar in ipairs(test_jars) do
  local fname = vim.fn.fnamemodify(jar, ":t")
  if not vim.tbl_contains(excluded_test_jars, fname) then
    table.insert(bundles, jar)
  end
end

-- Completion capabilities from blink.cmp
local capabilities = vim.lsp.protocol.make_client_capabilities()
local ok_blink, blink = pcall(require, "blink.cmp")
if ok_blink then
  capabilities = blink.get_lsp_capabilities(capabilities)
end

-- Java formatter settings (optional Eclipse XML exported from IntelliJ; set in lua/local.lua)
local format_settings = { enabled = true }
if vim.g.java_formatter_xml and vim.g.java_formatter_xml ~= "" then
  format_settings.settings = {
    url = vim.g.java_formatter_xml,
    profile = vim.g.java_formatter_profile,
  }
end

local config = {
  cmd = cmd,
  root_dir = root_dir,
  capabilities = capabilities,
  settings = {
    java = {
      eclipse = { downloadSources = true },
      maven = { downloadSources = true },
      configuration = { updateBuildConfiguration = "interactive" },
      signatureHelp = { enabled = true },
      format = format_settings,
      saveActions = { organizeImports = false },
      sources = {
        organizeImports = {
          starThreshold = 9999,
          staticStarThreshold = 9999,
        },
      },
      inlayHints = {
        parameterNames = { enabled = "literals" },
      },
    },
  },
  init_options = {
    bundles = bundles,
  },
  on_attach = function(_, bufnr)
    local spring_profile = vim.g.spring_profile or "local"
    local spring_vm_args = "-Dspring.profiles.active=" .. spring_profile
    if vim.g.spring_jvm_args and vim.g.spring_jvm_args ~= "" then
      spring_vm_args = spring_vm_args .. " " .. vim.g.spring_jvm_args
    end

    -- Enable DAP & JUnit test runner when debug bundles are installed
    if #debug_jars > 0 then
      jdtls.setup_dap({ hotcodereplace = "auto" })
      pcall(function()
        require("jdtls.dap").setup_dap_main_class_configs({
          config_overrides = {
            vmArgs = spring_vm_args,
          },
        })
      end)
    end

    local function map(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = "Java: " .. desc })
    end

    -- IntelliJ-style Java refactorings
    map("n", "<leader>jo", jdtls.organize_imports, "Organize imports")
    map("n", "<leader>jv", jdtls.extract_variable, "Extract variable")
    map("v", "<leader>jv", function() jdtls.extract_variable(true) end, "Extract variable")
    map("n", "<leader>jc", jdtls.extract_constant, "Extract constant")
    map("v", "<leader>jc", function() jdtls.extract_constant(true) end, "Extract constant")
    map("v", "<leader>jm", function() jdtls.extract_method(true) end, "Extract method")

    -- JUnit test running (single method under cursor, current file, or full Maven suite)
    map("n", "<leader>tn", jdtls.test_nearest_method, "Test nearest method (JUnit)")
    map("n", "<leader>tf", jdtls.test_class, "Test current class (JUnit)")

    local runner = require("runner")
    local mvn_cmd = vim.uv.fs_stat(root_dir .. "/mvnw") and "./mvnw" or "mvn"

    map("n", "<leader>ts", function()
      runner.run(mvn_cmd .. " test", { cwd = root_dir })
    end, "Test full Maven suite")

    map("n", "<leader>jb", function()
      runner.run(mvn_cmd .. " test-compile", { cwd = root_dir })
    end, "Maven test-compile")

    -- Spring Boot run (runs in its own slot so tests don't kill it;
    -- toggle logs with <leader>jl and stop with <leader>jx from any buffer)
    map("n", "<leader>jr", function()
      local cmd_str = mvn_cmd
        .. " spring-boot:run -Dspring-boot.run.profiles="
        .. vim.fn.shellescape(spring_profile)
      if vim.g.spring_jvm_args and vim.g.spring_jvm_args ~= "" then
        cmd_str = cmd_str
          .. " -Dspring-boot.run.jvmArguments="
          .. vim.fn.shellescape(vim.g.spring_jvm_args)
      end
      runner.run(cmd_str, { cwd = root_dir, name = "spring", height = 16 })
    end, "Run Spring Boot (" .. spring_profile .. ")")

    -- Optional manual IntelliJ CLI formatter using raw IntelliJ Code Style XML
    vim.api.nvim_buf_create_user_command(bufnr, "JavaFormatIdea", function()
      local idea_bin = vim.g.idea_bin
      local xml = vim.g.idea_formatter_xml
      if not idea_bin or not xml then
        vim.notify("Set vim.g.idea_bin and vim.g.idea_formatter_xml in lua/local.lua first.", vim.log.levels.WARN)
        return
      end
      vim.cmd("write")
      local file = vim.api.nvim_buf_get_name(bufnr)
      vim.notify("Running IntelliJ formatter...", vim.log.levels.INFO)
      vim.system({ idea_bin, "format", "-s", xml, file }, {}, function(res)
        vim.schedule(function()
          if res.code == 0 then
            vim.cmd("checktime")
            vim.notify("Formatted with IntelliJ style XML.", vim.log.levels.INFO)
          else
            vim.notify("IntelliJ format failed:\n" .. (res.stderr or ""), vim.log.levels.ERROR)
          end
        end)
      end)
    end, { desc = "Format current Java file via IntelliJ CLI XML" })
  end,
}

jdtls.start_or_attach(config)
