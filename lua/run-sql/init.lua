local M = {}

M.config = {}
M.adapters = {}

function M.setup(opts)
  opts = opts or {}
  M.config = opts
  
  -- Create :Sql command
  vim.api.nvim_create_user_command("Sql", function(args)
    local subcommand = args.fargs[1]
    
    if subcommand == "setup" then
      M.setup_connection()
    else
      vim.notify("Unknown subcommand: " .. (subcommand or "none"), vim.log.levels.ERROR)
    end
  end, {
    nargs = "+",
    complete = function()
      return { "setup" }
    end,
  })
  
  vim.notify("run-sql.nvim loaded!")
end

function M.register_adapter(name, adapter)
  M.adapters[name] = adapter
end

function M.get_connection_path(adapter_name)
  local data_path = vim.fn.stdpath("data")
  return data_path .. "/run-sql.nvim/" .. adapter_name .. "/connections.json"
end

function M.save_connection(adapter_name, config)
  local path = M.get_connection_path(adapter_name)
  local dir = vim.fn.fnamemodify(path, ":h")
  
  -- Create directory if it doesn't exist
  vim.fn.mkdir(dir, "p")
  
  -- Save connection config as JSON
  local json = vim.fn.json_encode(config)
  local file = io.open(path, "w")
  if file then
    file:write(json)
    file:close()
    vim.notify("Connection saved to " .. path)
  else
    vim.notify("Failed to save connection", vim.log.levels.ERROR)
  end
end

function M.load_connection(adapter_name)
  local path = M.get_connection_path(adapter_name)
  local file = io.open(path, "r")
  
  if not file then
    return nil
  end
  
  local json = file:read("*all")
  file:close()
  
  return vim.fn.json_decode(json)
end

function M.setup_connection()
  -- First, ask which adapter to use
  local adapter_names = vim.tbl_keys(M.adapters)
  
  if #adapter_names == 0 then
    vim.notify("No adapters registered!", vim.log.levels.ERROR)
    return
  end
  
  local adapter_list = table.concat(adapter_names, ", ")
  
  vim.ui.input({ prompt = "Adapter (" .. adapter_list .. "): " }, function(adapter_name)
    if not adapter_name then return end
    
    local adapter = M.adapters[adapter_name]
    if not adapter then
      vim.notify("Unknown adapter: " .. adapter_name, vim.log.levels.ERROR)
      return
    end
    
    -- Get the schema from the adapter
    local schema = adapter.get_config_schema()
    
    -- Recursively prompt for each field
    local config = {}
    local function prompt_next(index)
      if index > #schema then
        -- All fields collected, save the connection
        M.save_connection(adapter_name, config)
        
        M.config.connection = {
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
end

return M
