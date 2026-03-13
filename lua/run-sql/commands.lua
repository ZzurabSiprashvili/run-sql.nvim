local config = require("run-sql.config")

local M = {}

function M.setup()
	vim.api.nvim_create_user_command("Sql", function(args)
		local subcommand = args.fargs[1]
		local arg2 = args.fargs[2]

		if subcommand == "setup" then
			config.setup_connection()
		elseif subcommand == "list" then
			config.list_connections()
		elseif subcommand == "use" then
			config.use_connection(arg2)
		elseif subcommand == "delete" then
			config.delete_connection(arg2)
		elseif subcommand == "disconnect" then
			config.disconnect()
		elseif subcommand == "active" then
			config.show_active_connection()
		else
			vim.notify(
				"\nUnknown subcommand: " .. (subcommand or "none"),
				vim.log.levels.ERROR,
				{ title = "run-sql.nvim" }
			)
		end
	end, {
		nargs = "+",
		complete = function(_, line)
			local args = vim.split(line, "%s+")
			if #args == 2 then
				return { "setup", "list", "use", "delete", "disconnect", "active" }
			elseif #args == 3 then
				local subcommand = args[2]
				if subcommand == "use" or subcommand == "delete" then
					local all_connections = config.get_all_connections()
					local names = {}
					for _, conn in ipairs(all_connections) do
						table.insert(names, conn.name)
					end
					return names
				end
			end
			return {}
		end,
	})
end

return M
