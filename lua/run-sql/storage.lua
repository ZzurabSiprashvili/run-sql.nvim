local M = {}

function M.get_connections_path(adapter_name)
	local data_path = vim.fn.stdpath("data")
	return data_path .. "/run-sql.nvim/" .. adapter_name .. "/connections.json"
end

function M.save_connection(adapter_name, connection_name, config)
	local path = M.get_connections_path(adapter_name)
	local dir = vim.fn.fnamemodify(path, ":h")

	vim.fn.mkdir(dir, "p")

	local connections = M.load_all_connections(adapter_name) or {}
	connections[connection_name] = config

	local json = vim.fn.json_encode(connections)
	local file = io.open(path, "w")
	if file then
		file:write(json)
		file:close()
		vim.notify("\nConnection '" .. connection_name .. "' saved", vim.log.levels.INFO, { title = "run-sql.nvim" })
		return true
	else
		vim.notify("\nFailed to save connection", vim.log.levels.ERROR, { title = "run-sql.nvim" })
		return false
	end
end

function M.load_all_connections(adapter_name)
	local path = M.get_connections_path(adapter_name)
	local file = io.open(path, "r")

	if not file then
		return {}
	end

	local json = file:read("*all")
	file:close()

	if json == "" then
		return {}
	end

	return vim.fn.json_decode(json)
end

function M.delete_connection(adapter_name, connection_name)
	local connections = M.load_all_connections(adapter_name)
	connections[connection_name] = nil

	local path = M.get_connections_path(adapter_name)
	local json = vim.fn.json_encode(connections)
	local file = io.open(path, "w")
	if file then
		file:write(json)
		file:close()
		return true
	else
		return false
	end
end

return M
