return {
    on_attach = function(client, buf_id)
        -- Reduce very long list of triggers
        client.server_capabilities.completionProvider.triggerCharacters = { ".", ":", "#", "(" }
    end,
    settings = {
        Lua = {},
    },
}
