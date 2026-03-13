local config = require("run-sql.config")
local adapters = require("run-sql.adapters")

local M = {}

function M.run_query()
	if not config.active_connection then
		vim.notify("\nNo active connection. Use :Sql use first", vim.log.levels.ERROR, { title = "run-sql.nvim" })
		return
	end

	vim.cmd('noau normal! "vy"')
	local query = vim.fn.getreg("v")

	if query == "" or query == nil then
		vim.notify("\nNo text selected", vim.log.levels.WARN, { title = "run-sql.nvim" })
		return
	end

	local adapter = adapters.get(config.active_connection.adapter)
	if not adapter then
		vim.notify(
			"\nAdapter not found: " .. config.active_connection.adapter,
			vim.log.levels.ERROR,
			{ title = "run-sql.nvim" }
		)
		return
	end

	adapter.run(config.active_connection, query)
end

return M
