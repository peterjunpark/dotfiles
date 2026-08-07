vim.keymap.set("n", "<localleader>a", function()
    vim.cmd.RustLsp("codeAction")
end, { desc = "Rust action", buffer = true })

vim.keymap.set("n", "K", function()
    vim.cmd.RustLsp({ "hover", "actions" })
end, { buffer = true })
