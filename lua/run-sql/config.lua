local storage = require("run-sql.storage")
local adapters = require("run-sql.adapters")

local M = {}

M.active_connection = nil

function M.get_all_connections()
	local all_connections = {}

	for adapter_name, _ in pairs(adapters.registry) do
		local connections = storage.load_all_connections(adapter_name)

		for conn_name, conn_config in pairs(connections) do
			table.insert(all_connections, {
				name = conn_name,
				adapter = adapter_name,
				config = conn_config,
			})
		end
	end

	return all_connections
end

function M.list_connections()
	local found_any = false
	local output = {}

	for adapter_name, _ in pairs(adapters.registry) do
		local connections = storage.load_all_connections(adapter_name)

		if connections and next(connections) then
			found_any = true
			table.insert(output, "=== " .. adapter_name .. " ===")

			for conn_name, conn_config in pairs(connections) do
				local display = "  • " .. conn_name .. " (" .. (conn_config.database or "unknown") .. ")"
				table.insert(output, display)
			end
		end
	end

	if not found_any then
		vim.notify("\nNo connections configured", vim.log.levels.WARN, { title = "run-sql.nvim" })
	else
		vim.notify("\n" .. table.concat(output, "\n"), vim.log.levels.INFO, { title = "run-sql.nvim" })
	end
end

function M.use_connection(connection_name)
	local all_connections = M.get_all_connections()

	if #all_connections == 0 then
		vim.notify("\nNo connections available. Run :Sql setup first", vim.log.levels.WARN, { title = "run-sql.nvim" })
		return
	end

	if not connection_name then
		vim.notify("\nUsage: :Sql use <connection-name>", vim.log.levels.ERROR, { title = "run-sql.nvim" })
		return
	end

	local selected_conn = nil
	for _, conn in ipairs(all_connections) do
		if conn.name == connection_name then
			selected_conn = conn
			break
		end
	end

	if not selected_conn then
		vim.notify(
			"\nConnection '" .. connection_name .. "' not found",
			vim.log.levels.ERROR,
			{ title = "run-sql.nvim" }
		)
		return
	end

	M.active_connection = selected_conn
	vim.notify(
		"\nUsing connection: " .. connection_name .. " (" .. selected_conn.config.database .. ")",
		vim.log.levels.INFO,
		{ title = "run-sql.nvim" }
	)
end

function M.disconnect()
	if not M.active_connection then
		vim.notify("\nNo active connection", vim.log.levels.WARN, { title = "run-sql.nvim" })
		return
	end

	local conn_name = M.active_connection.name
	M.active_connection = nil
	vim.notify("\nDisconnected from: " .. conn_name, vim.log.levels.INFO, { title = "run-sql.nvim" })
end

function M.show_active_connection()
	if not M.active_connection then
		vim.notify("\nNo active connection", vim.log.levels.WARN, { title = "run-sql.nvim" })
		return
	end

	local display = M.active_connection.name .. " (" .. M.active_connection.config.database .. ")"
	vim.notify("\n" .. display, vim.log.levels.INFO, { title = "run-sql.nvim" })
end

function M.delete_connection(connection_name)
	local all_connections = M.get_all_connections()

	if #all_connections == 0 then
		vim.notify("\nNo connections to delete", vim.log.levels.WARN, { title = "run-sql.nvim" })
		return
	end

	if not connection_name then
		vim.notify("\nUsage: :Sql delete <connection-name>", vim.log.levels.ERROR, { title = "run-sql.nvim" })
		return
	end

	local conn_to_delete = nil
	for _, conn in ipairs(all_connections) do
		if conn.name == connection_name then
			conn_to_delete = conn
			break
		end
	end

	if not conn_to_delete then
		vim.notify(
			"\nConnection '" .. connection_name .. "' not found",
			vim.log.levels.ERROR,
			{ title = "run-sql.nvim" }
		)
		return
	end

	local adapter_name = conn_to_delete.adapter
	local success = storage.delete_connection(adapter_name, connection_name)

	if success then
		if M.active_connection and M.active_connection.name == connection_name then
			M.active_connection = nil
			vim.notify(
				"\nConnection '" .. connection_name .. "' deleted and disconnected",
				vim.log.levels.INFO,
				{ title = "run-sql.nvim" }
			)
		else
			vim.notify(
				"\nConnection '" .. connection_name .. "' deleted",
				vim.log.levels.INFO,
				{ title = "run-sql.nvim" }
			)
		end
	else
		vim.notify("\nFailed to delete connection", vim.log.levels.ERROR, { title = "run-sql.nvim" })
	end
end

function M.setup_connection()
	local adapter_names = adapters.list()

	if #adapter_names == 0 then
		vim.notify("\nNo adapters registered!", vim.log.levels.ERROR, { title = "run-sql.nvim" })
		return
	end

	local adapter_list = table.concat(adapter_names, ", ")

	vim.ui.input({ prompt = "Adapter (" .. adapter_list .. "): " }, function(adapter_name)
		if not adapter_name then
			return
		end

		local adapter = adapters.get(adapter_name)
		if not adapter then
			vim.notify("\nUnknown adapter: " .. adapter_name, vim.log.levels.ERROR, { title = "run-sql.nvim" })
			return
		end

		vim.ui.input({ prompt = "Connection name: " }, function(connection_name)
			if not connection_name then
				return
			end

			local schema = adapter.get_config_schema()

			local config = {}
			local function prompt_next(index)
				if index > #schema then
					storage.save_connection(adapter_name, connection_name, config)

					M.active_connection = {
						name = connection_name,
						adapter = adapter_name,
						config = config,
					}
					return
				end

				local field = schema[index]
				vim.ui.input({
					prompt = field.prompt,
					default = field.default,
				}, function(value)
					if not value then
						return
					end
					config[field.name] = value
					prompt_next(index + 1)
				end)
			end

			prompt_next(1)
		end)
	end)
end

return M
