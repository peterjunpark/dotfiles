vim.keymap.set("n", "<localleader>e", "<cmd>.lua<CR>", { desc = "Lua: Execute line", buffer = true })
vim.keymap.set("v", "<localleader>e", ":lua<CR>", { desc = "Lua: Execute selection", buffer = true })
vim.keymap.set("n", "<localleader>s", "<cmd>source %<CR>", { desc = "Lua: Source file", buffer = true })
