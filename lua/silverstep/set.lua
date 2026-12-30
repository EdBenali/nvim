vim.opt.nu = true
vim.opt.relativenumber = true

vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true

vim.opt.smartindent = true

vim.opt.wrap = false

vim.opt.incsearch = true

vim.opt.termguicolors = true

vim.opt.scrolloff = 8

vim.opt.updatetime = 50

vim.opt.colorcolumn = "80"

vim.g.mapleader = " "

vim.opt.ignorecase = true          -- case-insensitive search...
vim.opt.smartcase = true           -- ...unless you type a capital
vim.opt.undofile = true            -- undotree history survives closing a file
vim.opt.signcolumn = "yes"         -- stops text jumping when errors appear
vim.opt.clipboard = "unnamedplus"  -- share the system clipboard
vim.diagnostic.config({ virtual_text = true })  -- show errors beside the code
