vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('user_lsp_attach', {clear = true}),
  callback = function(event)
    local opts = {buffer = event.buf}
    local luasnip = require('luasnip')

    vim.keymap.set('n', 'gd', function() vim.lsp.buf.definition() end, opts)
    vim.keymap.set('n', 'K', function() vim.lsp.buf.hover() end, opts)
    vim.keymap.set('n', '<leader>vws', function() vim.lsp.buf.workspace_symbol() end, opts)
    vim.keymap.set('n', '<leader>vd', function() vim.diagnostic.open_float() end, opts)
    vim.keymap.set('n', '[d', function() vim.diagnostic.jump({count = -1, float = true}) end, opts)
    vim.keymap.set('n', ']d', function() vim.diagnostic.jump({count = 1, float = true}) end, opts)
    vim.keymap.set('n', '<leader>vca', function() vim.lsp.buf.code_action() end, opts)
    vim.keymap.set('n', '<leader>vrr', function() vim.lsp.buf.references() end, opts)
    vim.keymap.set('n', '<leader>vrn', function() vim.lsp.buf.rename() end, opts)
    vim.keymap.set({'i', 's'}, '<C-l>', function() luasnip.jump(1) end)
    vim.keymap.set({'i', 's'}, '<C-j>', function() luasnip.jump(-1) end)
end,
})

local lsp_capabilities = require('cmp_nvim_lsp').default_capabilities()

vim.lsp.config('*', {
  capabilities = lsp_capabilities,
})

local js_root_markers = {'pnpm-lock.yaml', 'package-lock.json', 'yarn.lock', 'bun.lock', 'bun.lockb', '.git'}
local js_filetypes = {'javascript', 'javascriptreact', 'typescript', 'typescriptreact'}

local function project_bin(root, relative_path)
  local path = root and (root .. '/' .. relative_path)
  if path and vim.fn.executable(path) == 1 then
    return path
  end
end

local function typescript_major(root)
  local package_json = root .. '/node_modules/typescript/package.json'
  if vim.fn.filereadable(package_json) == 0 then
    return nil
  end
  local ok, package = pcall(vim.json.decode, table.concat(vim.fn.readfile(package_json), '\n'))
  if not ok or type(package.version) ~= 'string' then
    return nil
  end
  return tonumber(package.version:match('^(%d+)'))
end

local function uses_native_typescript(root)
  local major = typescript_major(root)
  return major ~= nil and major >= 7
end

-- TypeScript 7 has no tsserver, so the project's own compiler is the language server.
vim.lsp.config('tsgo', {
  cmd = function(dispatchers, config)
    local tsc = project_bin(config.root_dir, 'node_modules/.bin/tsc')
    return vim.lsp.rpc.start({tsc, '--lsp', '--stdio'}, dispatchers, {cwd = config.root_dir})
  end,
  filetypes = js_filetypes,
  root_dir = function(bufnr, on_dir)
    local root = vim.fs.root(bufnr, js_root_markers)
    if root and uses_native_typescript(root) then
      on_dir(root)
    end
  end,
})

vim.lsp.config('vtsls', {
  filetypes = js_filetypes,
  root_dir = function(bufnr, on_dir)
    local root = vim.fs.root(bufnr, js_root_markers)
    if root and not uses_native_typescript(root) then
      on_dir(root)
    end
  end,
})

vim.lsp.config('biome', {
  cmd = function(dispatchers, config)
    local biome = project_bin(config.root_dir, 'node_modules/.bin/biome') or 'biome'
    return vim.lsp.rpc.start({biome, 'lsp-proxy'}, dispatchers, {cwd = config.root_dir})
  end,
})

vim.lsp.config('pyrefly', {
  cmd = function(dispatchers, config)
    local pyrefly = project_bin(config.root_dir, '.venv/bin/pyrefly') or 'pyrefly'
    return vim.lsp.rpc.start({pyrefly, 'lsp'}, dispatchers, {cwd = config.root_dir})
  end,
})

vim.lsp.config('ruff', {
  cmd = function(dispatchers, config)
    local ruff = project_bin(config.root_dir, '.venv/bin/ruff') or 'ruff'
    return vim.lsp.rpc.start({ruff, 'server'}, dispatchers, {cwd = config.root_dir})
  end,
  on_attach = function(client)
    client.server_capabilities.hoverProvider = false
  end,
})

vim.lsp.config('lua_ls', {
  settings = {
    Lua = {
      runtime = {
        version = 'LuaJIT'
      },
      diagnostics = {
        globals = {'vim'},
      },
      workspace = {
        library = {
          vim.env.VIMRUNTIME,
        }
      }
    }
  }
})

require('mason').setup({})
require('mason-lspconfig').setup({
  ensure_installed = {
    'pyrefly', 'ruff',
    'vtsls', 'biome',
    'rust_analyzer', 'lua_ls', 'bashls', 'clangd',
  },
  automatic_enable = true,
})

vim.lsp.enable('tsgo')

local cmp = require('cmp')
local cmp_select = {behavior = cmp.SelectBehavior.Select}

-- this is the function that loads the extra snippets to luasnip
-- from rafamadriz/friendly-snippets
require('luasnip.loaders.from_vscode').lazy_load()

cmp.setup({
  sources = {
    {name = 'path'},
    {name = 'nvim_lsp'},
    {name = 'luasnip', keyword_length = 2},
    {name = 'buffer', keyword_length = 3},
  },
  mapping = cmp.mapping.preset.insert({
    ['<C-p>'] = cmp.mapping.select_prev_item(cmp_select),
    ['<C-n>'] = cmp.mapping.select_next_item(cmp_select),
    ['<C-y>'] = cmp.mapping.confirm({ select = true }),
    ['<C-Space>'] = cmp.mapping.complete(),
  }),
  snippet = {
    expand = function(args)
      require('luasnip').lsp_expand(args.body)
    end,
  },
})

-- Format on save
local formatters = { ruff = true, biome = true, rust_analyzer = true }

vim.api.nvim_create_autocmd('BufWritePre', {
  group = vim.api.nvim_create_augroup('user_format_on_save', {clear = true}),
  callback = function(event)
    local filter = function(client) return formatters[client.name] == true end
    local clients = vim.lsp.get_clients({bufnr = event.buf, method = 'textDocument/formatting'})
    if vim.iter(clients):any(filter) then
      vim.lsp.buf.format({bufnr = event.buf, filter = filter, timeout_ms = 2000})
    end
  end,
})

-- Use clippy for Rust checks
vim.lsp.config('rust_analyzer', {
  settings = {
    ['rust-analyzer'] = {
      check = { command = 'clippy' },
    },
  },
})
