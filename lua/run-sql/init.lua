local commands = require("run-sql.commands")
local adapters = require("run-sql.adapters")
local query = require("run-sql.query")

local M = {}

M.config = {}

function M.setup(opts)
	opts = opts or {}
	M.config = opts

	commands.setup()

	vim.keymap.set("v", "<leader>sr", function()
		query.run_query()
	end, { desc = "Run SQL query" })
end

function M.register_adapter(name, adapter)
	adapters.register(name, adapter)
end

return M
