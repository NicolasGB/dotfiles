local function register_codediff_provider()
  -- Marks for codediff hunks. codediff stores each hunk as two half-open,
  -- 1-based line ranges (original and modified side); an empty range means
  -- the other side inserted or removed lines at that point.
  local marked = {} -- tabpage -> { [bufnr] = true }
  local ctx

  local function collect(sess, bufnr)
    local changes = sess.stored_diff_result and sess.stored_diff_result.changes or {}
    local is_original = bufnr == sess.original_bufnr
    local own_type = is_original and "CodeDiffDelete" or "CodeDiffAdd"
    local last = vim.api.nvim_buf_line_count(bufnr) - 1
    local marks = {}
    for _, change in ipairs(changes) do
      local range = is_original and change.original or change.modified
      if range.end_line > range.start_line then
        for line = range.start_line, range.end_line - 1 do
          marks[#marks + 1] = { line = line - 1, type = own_type }
        end
      elseif not is_original then
        -- Lines removed from the original: one marker where they were
        marks[#marks + 1] = { line = math.min(math.max(range.start_line - 1, 0), last), type = "CodeDiffDelete" }
      end
    end
    return marks
  end

  local function session_of(bufnr)
    local lifecycle = package.loaded["codediff.ui.lifecycle"]
    local tab = lifecycle and lifecycle.find_tabpage_by_buffer(bufnr)
    return tab and lifecycle.get_session(tab), tab
  end

  local function clear_tab(tab, keep)
    for bufnr in pairs(marked[tab] or {}) do
      if not (keep and keep[bufnr]) and vim.api.nvim_buf_is_valid(bufnr) then
        ctx.clear_marks(bufnr)
      end
    end
    marked[tab] = keep
  end

  require("scrollbar.providers").register {
    name = "codediff",
    refresh_owner = { buffer = "provider" },
    setup = function(context)
      ctx = context
      local group = context.create_augroup("codediff")
      vim.api.nvim_create_autocmd("User", {
        group = group,
        pattern = "CodeDiffRender",
        callback = function(args)
          local tab = args.data and args.data.tabpage
          local sess = tab and require("codediff.ui.lifecycle").get_session(tab)
          if not sess then
            return
          end
          local now = {}
          for _, bufnr in ipairs { sess.original_bufnr, sess.modified_bufnr } do
            if bufnr and vim.api.nvim_buf_is_valid(bufnr) then
              now[bufnr] = true
              context.set_marks(bufnr, collect(sess, bufnr))
            end
          end
          -- Buffers of the previous file, e.g. a real file now shown alone
          clear_tab(tab, now)
        end,
      })
      vim.api.nvim_create_autocmd("User", {
        group = group,
        pattern = "CodeDiffClose",
        callback = function(args)
          local tab = args.data and args.data.tabpage
          if tab then
            clear_tab(tab, nil)
          end
        end,
      })
    end,
    refresh = function(bufnr)
      local sess = session_of(bufnr)
      if not sess or (bufnr ~= sess.original_bufnr and bufnr ~= sess.modified_bufnr) then
        return {}
      end
      return collect(sess, bufnr)
    end,
  }
end

return {
  {
    "petertriho/nvim-scrollbar",
    -- TODO: remove after 2026-11-16, when v2 lands on main
    branch = "refactor/v2",
    config = function()
      register_codediff_provider()
      require("scrollbar").setup {
        exclude = {
          -- A list replaces the plugin defaults (same as v1)
          filetypes = {
            "prompt",
            "TelescopePrompt",
            "noice",
            "neo-tree",
            "neo-tree-popup",
          },
        },
        providers = {
          cursor = false,
          gitsigns = false,
          search = false,
          marks = false, -- new in v2, off to match v1
        },
        marks = {
          Search = {
            text = { "━╸" },
            highlight = { fg = "#7FBBB3" },
          },
          Error = {
            text = { "━╸" },
            highlight = { fg = "#E67E80" },
          },
          Warn = {
            text = { "━╸" },
            highlight = { fg = "#DBBC7F" },
          },
          Info = {
            text = { "━╸" },
          },
          Hint = {
            text = { "━╸" },
          },
          Misc = {
            text = { "━╸" },
          },
          -- Hunks of the codediff provider above
          CodeDiffAdd = {
            text = { "━╸" },
            priority = 7,
            highlight = { fg = "#A7C080" },
          },
          CodeDiffDelete = {
            text = { "━╸" },
            priority = 7,
            highlight = { fg = "#E67E80" },
          },
        },
        scrollbar = {
          -- v1 had no track; drop it from the default layout
          layout = {
            columns = {
              { "thumb", "marks" },
            },
          },
          thumb = {
            highlight = { bg = "#414B50" },
          },
        },
      }
    end,
  },
}
