-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

vim.keymap.set("i", "<C-H>", "<C-w>", { noremap = true })
vim.keymap.set("i", "<C-j>", "<Esc>", { noremap = true })
vim.keymap.set("i", "jj", "<Esc>", { noremap = true })

vim.keymap.set("n", "k", "v:count == 0 ? 'gk' : 'k'", { expr = true })
vim.keymap.set("n", "j", "v:count == 0 ? 'gj' : 'j'", { expr = true })

vim.keymap.set("n", "<C-a>", "ggVG", { noremap = true })
vim.keymap.set({ "n", "v" }, "<C-S-v>", '"+p', { noremap = true })

vim.keymap.set("v", "<C-c>", '"+y', { noremap = true })
-- Append selection to system clipboard
vim.keymap.set("v", "<A-c>", function()
  vim.cmd('normal! "zy')
  local current = vim.fn.getreg("+")
  local added = vim.fn.getreg("z")
  local sep = (current ~= "" and not current:match("\n$")) and "\n" or ""
  vim.fn.setreg("+", current .. sep .. added)
end, { desc = "Append selection to clipboard" })

-- vim.keymap.set("n", "<Up>", "10k", { noremap = true })
-- vim.keymap.set("n", "<Down>", "10j", { noremap = true })
-- vim.keymap.set("v", "<Up>", "10k", { noremap = true })
-- vim.keymap.set("v", "<Down>", "10j", { noremap = true })

vim.keymap.set("c", "<C-H>", "<C-w>", { noremap = true })

vim.keymap.set("i", "<C-Backspace>", "<C-W>", { noremap = true, silent = true })

vim.keymap.set({ "n", "v" }, "<PageDown>", "<C-d>", { desc = "Half-page down" })
vim.keymap.set({ "n", "v" }, "<PageUp>", "<C-u>", { desc = "Half-page up" })

-- neovide
if vim.g.neovide then
  vim.keymap.set({ "n", "v", "s", "x", "o", "i", "l", "c", "t" }, "<C-S-V>", function()
    vim.api.nvim_paste(vim.fn.getreg("+"), true, -1)
  end, { noremap = true, silent = true })
  vim.keymap.set("n", "<C-->", function()
    vim.g.neovide_scale_factor = (vim.g.neovide_scale_factor or 1) * 0.9
  end)
  vim.keymap.set("n", "<C-=>", function()
    vim.g.neovide_scale_factor = (vim.g.neovide_scale_factor or 1) * 1.1
  end)
end

-- utils
vim.keymap.set("n", "<leader><C-y>", function()
  require("util.file-reader").copy_current_buffer()
end, { desc = "Copy current file content to clipboard" })
vim.keymap.set("n", "<leader><A-y>", function()
  require("util.file-reader").append_current_buffer()
end, { desc = "Append current file content to clipboard" })
vim.keymap.set("n", "<leader><C-p>", function()
  require("util.file-path").copy_current_buffer_path()
end, { desc = "Copy current file path to clipboard" })

-- Custom LLM
-- vim.keymap.set("n", "<leader>as", function()
--   require("util.custom-llm").setup_buffer()
-- end, { desc = "Setup new buffer for custom llm" })
-- vim.keymap.set("n", "<leader>ah", function()
--   require("util.custom-llm").get_chat_history()
-- end, { desc = "Get chat history" })
-- vim.keymap.set("n", "<leader>at", function()
--   require("util.custom-llm").count_tokens()
-- end, { desc = "Count tokens" })
-- vim.keymap.set("n", "<leader>ac", function()
--   require("util.custom-llm").send_chat()
-- end, { desc = "Send chat message" })
-- vim.keymap.set("n", "<leader>am", function()
--   require("util.custom-llm").select_model()
-- end, { desc = "Select AI model" })

-- session-vcs
local vcs = require("util.session-git")

vim.keymap.set("n", "<leader>vh", function()
  vcs.picker(0, { compare_mode = "prev" })
end, { desc = "Session VCS History (diff vs prev)" })

vim.keymap.set("n", "<leader>vd", function()
  vcs.picker(0, { compare_mode = "buffer" })
end, { desc = "Session VCS Diff vs Current Buffer" })

-- oil
vim.keymap.set("n", "'", "<CMD>Oil<CR>", { desc = "Open parent directory" })
vim.keymap.set("n", "<leader>'", "<cmd>cd %:p:h<cr>", { desc = "Change directory to current file" })
vim.keymap.set("n", "<leader>t", function()
  Snacks.terminal(nil, { cwd = vim.fn.expand("%:p:h") })
end, { desc = "Terminal in file directory" })

-- code-runner
-- vim.keymap.set("n", "<leader>rr", ":RunCode<CR>", { noremap = true, silent = false })
-- vim.keymap.set("n", "<leader>rf", ":RunFile<CR>", { noremap = true, silent = false })
-- vim.keymap.set("n", "<leader>rft", ":RunFile tab<CR>", { noremap = true, silent = false })
-- vim.keymap.set("n", "<leader>rp", ":RunProject<CR>", { noremap = true, silent = false })
-- vim.keymap.set("n", "<leader>rc", ":RunClose<CR>", { noremap = true, silent = false })
-- vim.keymap.set("n", "<leader>crf", ":CRFiletype<CR>", { noremap = true, silent = false })
-- vim.keymap.set("n", "<leader>crp", ":CRProjects<CR>", { noremap = true, silent = false })

-- diffview-plus
vim.keymap.set("n", "<leader>gh", "<cmd>DiffviewFileHistory<CR>", { desc = "Diffview Repo History" })

-- Run the git diff command and capture output as a list of lines
vim.keymap.set("n", "<leader>gr", function()
  vim.ui.input({ prompt = "Diff against commit/unstaged (default HEAD): " }, function(input)
    if input == nil then
      return
    end -- User cancelled with ESC

    -- If user just hit enter, input is "HEAD", so run standard git diff for unstaged changes.
    -- Otherwise, compare HEAD~N to HEAD based on what they typed.
    local cmd
    if input == "HEAD" or input == "" then
      cmd = "git diff"
    else
      local n = tonumber(input)
      if n and n >= 1 then
        cmd = string.format("git diff HEAD~%d HEAD", n)
      else
        cmd = "git diff " .. input -- Allows arbitrary commit hashes or refs if needed
      end
    end

    local handle = io.popen(cmd)
    if not handle then
      vim.notify("Failed to run git diff", vim.log.levels.ERROR)
      return
    end
    local result = handle:read("*a")
    handle:close()

    local lines = vim.split(result, "\n", { plain = true })

    vim.cmd("enew")
    local buf = vim.api.nvim_get_current_buf()
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)

    vim.bo[buf].filetype = "git"
    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].swapfile = false
    vim.bo[buf].readonly = true
  end)
end, { desc = "Git diff (default unstaged changes)" })

vim.keymap.set("n", "<leader>rr", function()
  require("util.run-code").run()
end, { desc = "Run Code in Snacks" })

vim.keymap.set("n", "<leader>fl", function()
  require("util.format-list").expand_inline_list()
end, { desc = "Expand / format inline list" })

vim.keymap.set(
  "n",
  "<leader>ut",
  "<cmd>ToggleBufferline<CR>",
  { desc = "Toggle Bufferline", noremap = true, silent = true }
)

vim.keymap.set("n", "<leader>st", function()
  Snacks.picker.treesitter()
end, { desc = "Search Treesitter Nodes" })

-- vim.keymap.set("n", "<leader>st", function()
--   local ft = vim.bo.filetype
--   Snacks.picker.treesitter({ filter = { [ft] = true } })
-- end, { desc = "Search All Treesitter Nodes" })

-- snacks-call-hierarchy
vim.keymap.set("n", "<leader>ci", function()
  Snacks.picker.call_hierarchy_in()
end, { desc = "Incoming call hierarchy" })
vim.keymap.set("n", "<leader>cu", function()
  Snacks.picker.call_hierarchy_out()
end, { desc = "Outgoing call hierarchy" })

-- treewalker
-- movement
vim.keymap.set({ "n", "v" }, "<Up>", "<cmd>Treewalker Up<cr>", { silent = true })
vim.keymap.set({ "n", "v" }, "<Down>", "<cmd>Treewalker Down<cr>", { silent = true })
vim.keymap.set({ "n", "v" }, "<Left>", "<cmd>Treewalker Left<cr>", { silent = true })
vim.keymap.set({ "n", "v" }, "<Right>", "<cmd>Treewalker Right<cr>", { silent = true })
-- swapping
vim.keymap.set("n", "<S-Up>", "<cmd>Treewalker SwapUp<cr>", { silent = true })
vim.keymap.set("n", "<S-Down>", "<cmd>Treewalker SwapDown<cr>", { silent = true })
vim.keymap.set("n", "<S-Left>", "<cmd>Treewalker SwapLeft<cr>", { silent = true })
vim.keymap.set("n", "<S-Right>", "<cmd>Treewalker SwapRight<cr>", { silent = true })

-- copilot
vim.keymap.set("n", "<leader>ct", function()
  require("copilot.suggestion").toggle_auto_trigger()

  if vim.b.copilot_suggestion_auto_trigger then
    print("Copilot: Auto-Trigger ON")
  else
    print("Copilot: Auto-Trigger OFF")
  end
end, { desc = "Toggle Copilot Auto-Trigger with Message" })

-- terminal
vim.keymap.set({ "n", "t" }, "<M-o>", function()
  local current_file = vim.fn.expand("%:p")
  local cwd = (current_file ~= "" and vim.bo.buftype == "") and vim.fn.fnamemodify(current_file, ":h")
    or (vim.fs.root(0, { ".git", "Cargo.toml", "go.mod", "package.json" }) or vim.fn.getcwd())
  Snacks.terminal.open(nil, {
    win = { position = "bottom", width = 0.4 },
    cwd = cwd,
  })
end, { desc = "New Terminal (Bottom)" })

vim.keymap.set({ "n", "t" }, "<M-i>", function()
  local current_file = vim.fn.expand("%:p")
  local cwd = (current_file ~= "" and vim.bo.buftype == "") and vim.fn.fnamemodify(current_file, ":h")
    or (vim.fs.root(0, { ".git", "Cargo.toml", "go.mod", "package.json" }) or vim.fn.getcwd())
  Snacks.terminal.open(nil, { win = { position = "right", width = 0.4 }, cwd = cwd })
end, { desc = "New Terminal (Right)" })

vim.keymap.set("t", "<C-d>", function()
  local bufnr = vim.api.nvim_get_current_buf()
  if vim.bo[bufnr].buftype == "terminal" then
    vim.api.nvim_buf_delete(bufnr, { force = true })
  else
    vim.notify("Current buffer is not a terminal", vim.log.levels.WARN)
  end
end, { desc = "Kill Terminal Process & Close" })

-- vscode
if vim.g.vscode then
  local vscode = require("vscode")

  vim.keymap.set("n", "<leader><leader>", function()
    -- vscode.call('fzf-quick-open.runFzfFileProjectRoot')
    vscode.call("workbench.action.quickOpen")
  end)
  vim.keymap.set("n", "<leader>sg", function()
    -- vscode.call('fzf-quick-open.runFzfSearchProjectRoot')
    -- vscode.call('workbench.action.quickTextSearch')
    vscode.call("periscope.search")
  end)
  vim.keymap.set("n", "<leader>a", function()
    vscode.call("workbench.action.gotoSymbol")
  end)
  vim.keymap.set("n", "<leader>bd", function()
    vscode.call("workbench.action.closeActiveEditor")
  end)
  vim.keymap.set("n", "<leader>bo", function()
    vscode.call("workbench.action.closeOtherEditors")
  end)
  vim.keymap.set("n", "'", function()
    vscode.call("oil-code.open")
  end)
  vim.keymap.set("n", "<cr>", function()
    vscode.call("oil-code.select")
  end)
  vim.keymap.set("n", "<leader>rr", function()
    vscode.call("code-runner.run")
  end)
end
