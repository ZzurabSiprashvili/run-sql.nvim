local M = {}

M.registry = {}

function M.register(name, adapter)
	M.registry[name] = adapter
end

function M.get(name)
	return M.registry[name]
end

function M.list()
	return vim.tbl_keys(M.registry)
end

return M
