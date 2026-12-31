-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

vim.api.nvim_create_user_command("ToggleBufferline", function()
  local current = vim.g.bufferline_enabled
  vim.g.bufferline_enabled = not current
  if vim.g.bufferline_enabled then
    require("bufferline").setup({})
  else
    vim.opt.showtabline = 0
  end
end, {})

vim.api.nvim_create_autocmd("ColorScheme", {
  pattern = "*",
  callback = function()
    -- Change 'fg' to your preferred hex code
    vim.api.nvim_set_hl(0, "CopilotSuggestion", { fg = "#999999" })
  end,
})

vim.api.nvim_create_autocmd("ColorScheme", {
  callback = function()
    vim.api.nvim_set_hl(0, "BlinkCmpGhostText", { fg = "#999999" })
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  pattern = { "go", "lua", "python", "rust", "typescript", "javascript", "php" },
  callback = function()
    vim.b.autoformat = true
  end,
})

local vcs = require("util.session-git")
local group = vim.api.nvim_create_augroup("LazyVimSessionVCS", { clear = true })

vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
  group = group,
  callback = function(ev)
    vcs.record(ev.buf)
  end,
})

vim.api.nvim_create_autocmd("BufWritePost", {
  group = group,
  callback = function(ev)
    vcs.record(ev.buf)
  end,
})

-- Seed buffers that opened before VeryLazy loaded this file
for _, buf in ipairs(vim.api.nvim_list_bufs()) do
  if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype == "" then
    vcs.record(buf)
  end
end

-- free memory when Neovim exits (already non-persistent)
vim.api.nvim_create_autocmd("VimLeavePre", {
  group = group,
  callback = function()
    vcs.clear_all()
  end,
})
