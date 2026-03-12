local M = {}

function M.setup(opts)
  opts = opts or {}
  -- Plugin setup code here
  vim.notify("run-sql.nvim loaded!")
end

return M
