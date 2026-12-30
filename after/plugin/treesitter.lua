require('nvim-treesitter').install({
  "python", "typescript", "tsx", "javascript", "json", "html", "css",
  "c", "lua", "bash", "vim", "vimdoc", "query", "markdown", "markdown_inline",
  "rust", "toml", "yaml",}
)

vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('user_treesitter', {clear = true}),
  callback = function(event)
    pcall(vim.treesitter.start, event.buf)
  end,
})
