# run-sql.nvim

A flexible and extensible Neovim plugin for running SQL queries directly from your editor. Supports multiple database adapters and provides an intuitive interface for managing database connections.

[sql-run.nvim](https://github.com/user-attachments/assets/e905c5b6-7d04-4630-969f-f4958afb1e97)


## Features

- 🚀 Run SQL queries directly from visual selection
- 🔌 Extensible adapter system for multiple database types
- 💾 Persistent connection management
- ⌨️ Simple command interface
- 🎯 Tab completion for commands and connection names
- 📦 Zero dependencies (bring your own database adapter)

## Installation

### Using [lazy.nvim](https://github.com/folke/lazy.nvim)

```lua
{
  "ZzurabSiprashvili/run-sql.nvim",
  config = function()
    require("run-sql").setup()
  end,
}
```

### Using [packer.nvim](https://github.com/wbthomason/packer.nvim)

```lua
use {
  "ZzurabSiprashvili/run-sql.nvim",
  config = function()
    require("run-sql").setup()
  end,
}
```

### Using [vim-plug](https://github.com/junegunn/vim-plug)

```vim
Plug 'ZzurabSiprashvili/run-sql.nvim'
lua require("run-sql").setup()
```

## Available Adapters

- **[PostgreSQL](https://github.com/ZzurabSiprashvili/run-sql-postgresql-adapter.nvim)** - Full PostgreSQL support with automatic clipboard copying

### Installation with PostgreSQL Adapter

Using [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
  "ZzurabSiprashvili/run-sql.nvim",
  dependencies = {
    "ZzurabSiprashvili/run-sql-postgresql-adapter.nvim",
  },
  config = function()
    local sql = require("run-sql")
    sql.setup()
    sql.register_adapter("postgresql", require("run-sql-postgresql-adapter"))
  end,
}
```

## Quick Start

1. **Install the plugin** and an adapter using your preferred plugin manager
2. **Setup a connection**: `:Sql setup`
3. **Select SQL text** in visual mode and press `<leader>sr` to run

## Commands

| Command | Description |
|---------|-------------|
| `:Sql setup` | Create a new database connection |
| `:Sql list` | List all configured connections |
| `:Sql use <name>` | Activate a specific connection |
| `:Sql active` | Show the currently active connection |
| `:Sql disconnect` | Disconnect from the active connection |
| `:Sql delete <name>` | Delete a saved connection |

## Key Mappings

| Mode | Key | Action |
|------|-----|--------|
| Visual | `<leader>sr` | Run selected SQL query |

## Creating Adapters

Adapters are the bridge between run-sql.nvim and your database. You can either use an existing adapter (see [Available Adapters](#available-adapters)) or create your own.

### Adapter Structure

```lua
local my_adapter = {
  -- Define the configuration schema
  get_config_schema = function()
    return {
      { name = "host", prompt = "Host: ", default = "localhost" },
      { name = "port", prompt = "Port: ", default = "5432" },
      { name = "database", prompt = "Database: " },
      { name = "user", prompt = "User: " },
      { name = "password", prompt = "Password: " },
    }
  end,
  
  -- Execute the query
  run = function(connection, query)
    -- connection.config contains the saved configuration
    -- connection.name contains the connection name
    -- query contains the SQL to execute
    
    -- Your implementation here
    -- Open a buffer, run the query, display results, etc.
  end,
}

-- Register the adapter
require("run-sql").register_adapter("my_database", my_adapter)
```

### Example: Custom Adapter

For a full-featured PostgreSQL adapter, check out [run-sql-postgresql-adapter.nvim](https://github.com/ZzurabSiprashvili/run-sql-postgresql-adapter.nvim).

Here's a simplified example of a custom adapter:

```lua
local postgres_adapter = {
  get_config_schema = function()
    return {
      { name = "host", prompt = "Host: ", default = "localhost" },
      { name = "port", prompt = "Port: ", default = "5432" },
      { name = "database", prompt = "Database: " },
      { name = "user", prompt = "User: " },
      { name = "password", prompt = "Password: " },
    }
  end,
  
  run = function(connection, query)
    local config = connection.config
    local cmd = string.format(
      "PGPASSWORD='%s' psql -h %s -p %s -U %s -d %s -c \"%s\"",
      config.password,
      config.host,
      config.port,
      config.user,
      config.database,
      query:gsub('"', '\\"')
    )
    
    vim.fn.jobstart(cmd, {
      on_stdout = function(_, data)
        if data then
          vim.notify(table.concat(data, "\n"), vim.log.levels.INFO)
        end
      end,
      on_stderr = function(_, data)
        if data then
          vim.notify(table.concat(data, "\n"), vim.log.levels.ERROR)
        end
      end,
    })
  end,
}

require("run-sql").register_adapter("postgres", postgres_adapter)
```

## Configuration

### Custom Setup

```lua
require("run-sql").setup({
  -- Add your configuration options here
  -- Currently minimal, but extensible for future features
})

-- Register your adapters
require("run-sql").register_adapter("postgres", require("my.adapters.postgres"))
require("run-sql").register_adapter("mysql", require("my.adapters.mysql"))
```

### Custom Key Mappings

```lua
-- Override the default mapping
vim.keymap.set("v", "<leader>sq", function()
  require("run-sql.query").run_query()
end, { desc = "Run SQL query" })
```

## Architecture

The plugin is organized into focused modules:

- **`init.lua`** - Plugin entry point and public API
- **`adapters.lua`** - Adapter registry management
- **`storage.lua`** - Connection persistence (JSON files)
- **`config.lua`** - Connection management logic
- **`query.lua`** - Query execution
- **`commands.lua`** - Vim command definitions

## Storage

Connections are stored as JSON files in:
```
~/.local/share/nvim/run-sql.nvim/<adapter-name>/connections.json
```

Each adapter has its own connections file for organization.

## Contributing

Contributions are welcome! Here are some ideas:

- Create adapters for popular databases (MySQL, SQLite, MongoDB, etc.)
- Add result formatting options
- Implement query history
- Add connection pooling
- Create a UI for managing connections

## License

MIT License - see [LICENSE](LICENSE) file for details

## Acknowledgments

Built with ❤️ for the Neovim community
