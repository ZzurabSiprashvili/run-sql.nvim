local M = {}

M.config = {}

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

function M.setup_connection()
  -- Prompt for connection details
  vim.ui.input({ prompt = "Adapter (postgresql): ", default = "postgresql" }, function(adapter)
    if not adapter then return end
    
    vim.ui.input({ prompt = "Host: ", default = "localhost" }, function(host)
      if not host then return end
      
      vim.ui.input({ prompt = "Port: ", default = "5432" }, function(port)
        if not port then return end
        
        vim.ui.input({ prompt = "Database: " }, function(database)
          if not database then return end
          
          vim.ui.input({ prompt = "User: " }, function(user)
            if not user then return end
            
            vim.ui.input({ prompt = "Password: " }, function(password)
              if not password then return end
              
              -- Store connection config
              M.config.connection = {
                adapter = adapter,
                host = host,
                port = port,
                database = database,
                user = user,
                password = password,
              }
              
              vim.notify("Connection configured: " .. adapter .. " @ " .. host .. ":" .. port .. "/" .. database)
            end)
          end)
        end)
      end)
    end)
  end)
end

return M
