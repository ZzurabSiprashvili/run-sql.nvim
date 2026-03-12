local M = {}

M.config = {}
M.adapters = {}
M.active_connection = nil

function M.setup(opts)
  opts = opts or {}
  M.config = opts
  
  -- Create :Sql command
  vim.api.nvim_create_user_command("Sql", function(args)
    local subcommand = args.fargs[1]
    local arg2 = args.fargs[2]
    
    if subcommand == "setup" then
      M.setup_connection()
    elseif subcommand == "list-connections" then
      M.list_connections()
    elseif subcommand == "use-connection" then
      M.use_connection(arg2)
    elseif subcommand == "delete-connection" then
      M.delete_connection(arg2)
    elseif subcommand == "disconnect" then
      M.disconnect()
    elseif subcommand == "active" then
      M.show_active_connection()
    else
      vim.notify("\nUnknown subcommand: " .. (subcommand or "none"), vim.log.levels.ERROR, { title = "run-sql.nvim" })
    end
  end, {
    nargs = "+",
    complete = function(_, line)
      local args = vim.split(line, "%s+")
      if #args == 2 then
        return { "setup", "list-connections", "use-connection", "delete-connection", "disconnect", "active" }
      elseif #args == 3 then
        local subcommand = args[2]
        if subcommand == "use-connection" or subcommand == "delete-connection" then
          local all_connections = M.get_all_connections()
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
  
  -- Add visual mode keymap for running SQL
  vim.keymap.set("v", "<leader>sr", function()
    M.run_query()
  end, { desc = "Run SQL query" })
  
end

function M.register_adapter(name, adapter)
  M.adapters[name] = adapter
end

function M.get_connections_path(adapter_name)
  local data_path = vim.fn.stdpath("data")
  return data_path .. "/run-sql.nvim/" .. adapter_name .. "/connections.json"
end

function M.save_connection(adapter_name, connection_name, config)
  local path = M.get_connections_path(adapter_name)
  local dir = vim.fn.fnamemodify(path, ":h")
  
  -- Create directory if it doesn't exist
  vim.fn.mkdir(dir, "p")
  
  -- Load existing connections or create new object
  local connections = M.load_all_connections(adapter_name) or {}
  
  -- Add/update the connection
  connections[connection_name] = config
  
  -- Save connections as JSON
  local json = vim.fn.json_encode(connections)
  local file = io.open(path, "w")
  if file then
    file:write(json)
    file:close()
    vim.notify("\nConnection '" .. connection_name .. "' saved", vim.log.levels.INFO, { title = "run-sql.nvim" })
  else
    vim.notify("\nFailed to save connection", vim.log.levels.ERROR, { title = "run-sql.nvim" })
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

function M.get_all_connections()
  local all_connections = {}
  
  for adapter_name, _ in pairs(M.adapters) do
    local connections = M.load_all_connections(adapter_name)
    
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
  
  for adapter_name, _ in pairs(M.adapters) do
    local connections = M.load_all_connections(adapter_name)
    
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
    vim.notify("\nUsage: :Sql use-connection <connection-name>", vim.log.levels.ERROR, { title = "run-sql.nvim" })
    return
  end
  
  -- Find the connection
  local selected_conn = nil
  for _, conn in ipairs(all_connections) do
    if conn.name == connection_name then
      selected_conn = conn
      break
    end
  end
  
  if not selected_conn then
    vim.notify("\nConnection '" .. connection_name .. "' not found", vim.log.levels.ERROR, { title = "run-sql.nvim" })
    return
  end
  
  -- Set as active connection
  M.active_connection = selected_conn
  vim.notify("\nUsing connection: " .. connection_name .. " (" .. selected_conn.config.database .. ")", vim.log.levels.INFO, { title = "run-sql.nvim" })
end

function M.disconnect()
  if not M.active_connection then
    vim.notify("\nNo active connection", vim.log.levels.WARN)
    return
  end
  
  local conn_name = M.active_connection.name
  M.active_connection = nil
  vim.notify("\nDisconnected from: " .. conn_name, vim.log.levels.INFO, { title = "run-sql.nvim" })
end

function M.show_active_connection()
  if not M.active_connection then
    vim.notify("\nNo active connection", vim.log.levels.WARN)
    return
  end
  
  local display = M.active_connection.name .. " (" .. M.active_connection.config.database .. ")"
  vim.notify("\n" .. display, vim.log.levels.INFO, { title = "run-sql.nvim" })
end

function M.delete_connection()
  local all_connections = M.get_all_connections()
  
  if #all_connections == 0 then
    vim.notify("\nNo connections to delete", vim.log.levels.WARN, { title = "run-sql.nvim" })
    return
  end
  
  -- Build list of connection names for prompt
  local connection_names = {}
  for _, conn in ipairs(all_connections) do
    table.insert(connection_names, conn.name)
  end
  
  local conn_list = table.concat(connection_names, ", ")
  
  vim.ui.input({ prompt = "Delete connection (" .. conn_list .. "): " }, function(connection_name)
    if not connection_name then return end
    
    -- Find the connection to delete
    local conn_to_delete = nil
    for _, conn in ipairs(all_connections) do
      if conn.name == connection_name then
        conn_to_delete = conn
        break
      end
    end
    
    if not conn_to_delete then
      vim.notify("\nConnection '" .. connection_name .. "' not found", vim.log.levels.ERROR, { title = "run-sql.nvim" })
      return
    end
    
    -- Load connections for this adapter
    local adapter_name = conn_to_delete.adapter
    local connections = M.load_all_connections(adapter_name)
    
    -- Remove the connection
    connections[connection_name] = nil
    
    -- Save updated connections
    local path = M.get_connections_path(adapter_name)
    local json = vim.fn.json_encode(connections)
    local file = io.open(path, "w")
    if file then
      file:write(json)
      file:close()
      
      -- Auto-disconnect if it was the active connection
      if M.active_connection and M.active_connection.name == connection_name then
        M.active_connection = nil
        vim.notify("\nConnection '" .. connection_name .. "' deleted and disconnected", vim.log.levels.INFO, { title = "run-sql.nvim" })
      else
        vim.notify("\nConnection '" .. connection_name .. "' deleted", vim.log.levels.INFO, { title = "run-sql.nvim" })
      end
    else
      vim.notify("\nFailed to delete connection", vim.log.levels.ERROR, { title = "run-sql.nvim" })
    end
  end)
end

function M.run_query()
  if not M.active_connection then
    vim.notify("\nNo active connection. Use :Sql use-connection first", vim.log.levels.ERROR, { title = "run-sql.nvim" })
    return
  end
  
  -- Get the visually selected text
  vim.cmd('noau normal! "vy"')
  local query = vim.fn.getreg('v')
  
  if query == "" or query == nil then
    vim.notify("\nNo text selected", vim.log.levels.WARN, { title = "run-sql.nvim" })
    return
  end
  
  -- Get the adapter
  local adapter = M.adapters[M.active_connection.adapter]
  if not adapter then
    vim.notify("\nAdapter not found: " .. M.active_connection.adapter, vim.log.levels.ERROR, { title = "run-sql.nvim" })
    return
  end
  
  -- Run the query using the adapter
  adapter.run(M.active_connection, query)
end

function M.setup_connection()
  -- First, ask which adapter to use
  local adapter_names = vim.tbl_keys(M.adapters)
  
  if #adapter_names == 0 then
    vim.notify("\nNo adapters registered!", vim.log.levels.ERROR, { title = "run-sql.nvim" })
    return
  end
  
  local adapter_list = table.concat(adapter_names, ", ")
  
  vim.ui.input({ prompt = "Adapter (" .. adapter_list .. "): " }, function(adapter_name)
    if not adapter_name then return end
    
    local adapter = M.adapters[adapter_name]
    if not adapter then
      vim.notify("\nUnknown adapter: " .. adapter_name, vim.log.levels.ERROR, { title = "run-sql.nvim" })
      return
    end
    
    -- Ask for connection name
    vim.ui.input({ prompt = "Connection name: " }, function(connection_name)
      if not connection_name then return end
      
      -- Get the schema from the adapter
      local schema = adapter.get_config_schema()
      
      -- Recursively prompt for each field
      local config = {}
      local function prompt_next(index)
        if index > #schema then
          -- All fields collected, save the connection
          M.save_connection(adapter_name, connection_name, config)
          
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
          default = field.default 
        }, function(value)
          if not value then return end
          config[field.name] = value
          prompt_next(index + 1)
        end)
      end
      
      prompt_next(1)
    end)
  end)
end

return M
