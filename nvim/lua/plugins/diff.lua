return {
  {
    "sindrets/diffview.nvim",
  },
  {
    "esmuellert/codediff.nvim",
    dependencies = { "MunifTanjim/nui.nvim" },
    cmd = "CodeDiff",
    opts = {
      diff = {
        jump_to_first_change = false,
      },
      keymaps = {
        view = {
          next_hunk = "<C-n>",
          prev_hunk = "<C-p>",
        },
      },
    },
    config = function(_, opts)
      require("codediff").setup(opts)

      -- codediff closes its tab with :tabclose. The tab's scrollbar floats
      -- get closed by nvim-scrollbar's WinClosed handler while Neovim walks
      -- the window list, so the walk stops early and :tabclose fails with
      -- E445. Hide the scrollbar for the duration of the close instead of
      -- excluding codediff tabs from it.
      local lifecycle = require("codediff.ui.lifecycle")
      local close = lifecycle.close
      lifecycle.close = function(...)
        local has_scrollbar, scrollbar = pcall(require, "scrollbar")
        local visible = has_scrollbar and require("scrollbar.renderer").is_visible()
        if visible then
          scrollbar.hide()
        end
        local ok, result = pcall(close, ...)
        if visible then
          scrollbar.show()
        end
        if not ok then
          error(result, 0)
        end
        return result
      end
    end,
  },
  "clabby/difftastic.nvim",
  dependencies = { "MunifTanjim/nui.nvim" },
  config = function()
    require("difftastic-nvim").setup {
      download = true, -- Auto-download pre-built binary
    }
  end,
}
