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
        -- All fields collected
        M.config.connection = {
          adapter = adapter_name,
          config = config,
        }
        vim.notify("Connection configured: " .. adapter_name)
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
