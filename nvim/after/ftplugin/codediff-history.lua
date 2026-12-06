-- codediff.nvim's history panel only shows each commit's subject: K opens the full message in a
-- tall float that grows upwards from the cursor (the panel sits at the bottom of the screen).
-- On a file row, the commit is the nearest commit row above it. K again enters the float, q
-- closes it; moving the cursor closes it too.
local function commit_under_cursor()
  local row = vim.api.nvim_win_get_cursor(0)[1]
  for lnum = row, 1, -1 do
    local line = vim.api.nvim_buf_get_lines(0, lnum - 1, lnum, false)[1] or ""
    local hash = line:match("%f[%w](%x%x%x%x%x%x%x+)%f[^%w]")
    if hash then
      return hash
    end
  end
end

local float = nil
local entering = false

vim.keymap.set("n", "K", function()
  if float and vim.api.nvim_win_is_valid(float) then
    entering = true
    vim.api.nvim_set_current_win(float)
    entering = false
    return
  end
  local hash = commit_under_cursor()
  if not hash then
    return
  end
  local out = vim.fn.systemlist({ "git", "show", "-s", "--format=%h %an, %ar%n%n%B", hash })
  if vim.v.shell_error ~= 0 then
    vim.notify(table.concat(out, "\n"), vim.log.levels.WARN)
    return
  end
  while #out > 0 and out[#out] == "" do
    table.remove(out)
  end

  -- As wide as the longest line (commit bodies wrap around 72-100 columns), as tall as the text
  -- once wrapped, limited by the room above the cursor.
  local longest = 0
  for _, line in ipairs(out) do
    longest = math.max(longest, vim.fn.strdisplaywidth(line))
  end
  local width = math.min(longest + 1, 100, vim.o.columns - 4)
  local wrapped = 0
  for _, line in ipairs(out) do
    wrapped = wrapped + math.max(1, math.ceil(vim.fn.strdisplaywidth(line) / width))
  end
  local cursor_row = vim.fn.screenpos(0, vim.fn.line("."), 1).row
  local height = math.max(1, math.min(wrapped, cursor_row - 3))

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, out)
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "gitcommit"
  float = vim.api.nvim_open_win(buf, false, {
    relative = "cursor",
    anchor = "SW",
    row = 0,
    col = 0,
    width = width,
    height = height,
    border = "rounded",
    style = "minimal",
    title = " " .. hash .. " ",
  })
  vim.wo[float].wrap = true
  vim.wo[float].linebreak = true
  vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, nowait = true })

  local source = vim.api.nvim_get_current_buf()
  -- Closes the float when the cursor leaves the commit, but not when K enters the float.
  vim.api.nvim_create_autocmd({ "CursorMoved", "BufLeave" }, {
    buffer = source,
    callback = function()
      if entering then
        return
      end
      if float and vim.api.nvim_win_is_valid(float) then
        vim.api.nvim_win_close(float, true)
      end
      return true -- removes this autocmd
    end,
  })
end, { desc = "Full commit message", buffer = true })
