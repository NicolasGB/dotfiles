-- Which server rustaceanvim drives. Defaults to rust-glancer, to compare with rust-analyzer:
--   RUST_LSP=rust-analyzer nvim
local use_glancer = vim.env.RUST_LSP ~= "rust-analyzer"

-- rust-glancer only reads `initializationOptions`. rustaceanvim fills those from the
-- "rust-analyzer" settings key, so these go under that key even though the schema is glancer's.
-- https://rust-glancer.github.io/docs/usage/CONFIGURE.html
local glancer_settings = {
  cargo = { allFeatures = true },
  -- Cargo diagnostics are off by default
  diagnostics = {
    onStartup = true,
    onSave = true,
    command = "clippy",
  },
}

local rust_analyzer_settings = {
  cargo = { features = "all" },
  assist = {
    importEnforceGranularity = true,
    importPrefix = "crate",
  },
  checkOnSave = {
    enable = true,
    command = "clippy",
    features = "all",
  },
  inlayHints = {
    lifetimeElisionHints = {
      enable = true,
      useParameterNames = true,
    },
  },
  procMacro = {
    enable = true,
  },
}

return {
  {
    "mrcjkb/rustaceanvim",
    version = "^7", -- Recommended
    dependencies = {},
    init = function()
      -- Configure rustaceanvim here
      vim.g.rustaceanvim = {
        tools = {
          float_win_config = {
            border = "rounded",
          },
        },
        server = {
          on_attach = function(_, b)
            vim.lsp.inlay_hint.enable(true, { bufnr = b })

            -- Setup the hover func
            vim.keymap.set(
              "n",
              "K", -- Override Neovim's built-in hover keymap with rustaceanvim's hover actions
              function()
                vim.cmd.RustLsp { "hover", "actions" }
              end,
              { desc = "Rust hover actions", silent = true, buffer = b }
            )

            -- rust-glancer has no flyCheck request, it runs clippy on save
            local fly_check = use_glancer and "<cmd>write<CR>" or "<cmd>RustLsp flyCheck<CR>"
            vim.keymap.set("n", "<leader>ll", fly_check, { desc = "Rust fly check", buffer = b })
          end,
          default_settings = {
            ["rust-analyzer"] = use_glancer and glancer_settings or rust_analyzer_settings,
          },
          -- .vscode/settings.json holds rust-analyzer options, which don't fit glancer's schema
          load_vscode_settings = not use_glancer,
          -- nil keeps rustaceanvim's own rust-analyzer lookup
          cmd = use_glancer and { "rust-glancer", "lsp" } or nil,
          -- standalone = true,
        },
        -- DAP configuration
        dap = {},
      }
    end,
    ft = { "rust" },
  },
  {
    "saecki/crates.nvim",
    event = { "BufRead Cargo.toml" },
    config = function()
      local crates = require "crates"
      crates.setup {
        lsp = {
          enabled = true,
          actions = true,
          completion = true,
          hover = true,
        },
      }
      crates.show()
    end,
  },
  -- {
  --   "nwiizo/cargo.nvim",
  --   build = "cargo build --release",
  --   config = function()
  --     require("cargo").setup {
  --       float_window = true,
  --       window_width = 0.8,
  --       window_height = 0.8,
  --       border = "rounded",
  --       auto_close = true,
  --       close_timeout = 5000,
  --     }
  --   end,
  --   ft = { "rust" },
  --   cmd = {
  --     "CargoBench",
  --     "CargoBuild",
  --     "CargoClean",
  --     "CargoDoc",
  --     "CargoNew",
  --     "CargoRun",
  --     "CargoTest",
  --     "CargoUpdate",
  --   },
  -- },
}
