vim.api.nvim_create_autocmd("BufReadPre", {
  group = vim.api.nvim_create_augroup("lispyclouds-ts-start", { clear = true }),
  desc = "Setup LSP",
  once = true,
  callback = function()
    local lsps = {
      -- https://clojure-lsp.io/installation/
      clojure_lsp = {
        cmd = { "clojure-lsp" },
        filetypes = { "clojure", "edn" },
        root_markers = {
          "bb.edn",
          "deps.edn",
          "project.clj",
        },
      },
      -- go install golang.org/x/tools/gopls@latest
      gopls = {
        cmd = { "gopls" },
        filetypes = { "go", "gomod", "gowork", "gotmpl" },
        root_markers = { "go.mod" },
        settings = {
          gopls = {
            hints = {
              assignVariableTypes = true,
              compositeLiteralFields = true,
              compositeLiteralTypes = true,
              constantValues = true,
              functionTypeParameters = true,
              parameterNames = true,
              rangeVariableTypes = true,
            },
          },
        },
      },
      -- https://docs.astral.sh/ruff/installation/
      ruff = {
        cmd = { "ruff", "server" },
        filetypes = { "python" },
        root_markers = {
          "pyproject.toml",
          "ruff.toml",
          ".ruff.toml",
        },
      },
      -- uv pip install ty
      -- ty = {
      --   cmd = { "ty", "server" },
      --   filetypes = { "python" },
      --   root_markers = {
      --     "pyproject.toml",
      --   },
      -- },
      -- uv pip install pyrefly
      pyrefly = {
        cmd = { "pyrefly", "lsp" },
        filetypes = { "python" },
        root_markers = {
          "pyproject.toml",
        },
      },
      -- npm install --global yaml-language-server
      yamlls = {
        cmd = { "yaml-language-server", "--stdio" },
        filetypes = { "yaml" },
        settings = {
          yaml = { keyOrdering = false },
        },
      },
    }
    local on_attach = function(client, buffer)
      local buf = vim.lsp.buf
      local show_ih = false

      if client.server_capabilities.completionProvider ~= nil then
        -- trigger on all chars if supported
        local chars = {}
        for i = 32, 126 do
          table.insert(chars, string.char(i))
        end

        client.server_capabilities.completionProvider.triggerCharacters = chars
      end

      vim.lsp.completion.enable(true, client.id, buffer, { autotrigger = true })

      -- better completion nav
      local next, prev = "<C-j>", "<C-k>"
      vim.keymap.set("i", next, [[pumvisible() ? "\<C-n>" : "\]] .. next .. [["]], { expr = true, buffer = buffer })
      vim.keymap.set("i", prev, [[pumvisible() ? "\<C-p>" : "\]] .. prev .. [["]], { expr = true, buffer = buffer })

      require("impl").map({
        ["<leader>fb"] = {
          action = buf.format,
          opts = {
            desc = "LSP [F]ormat [B]uffer",
            buffer = buffer,
          },
        },
        ["<leader>ca"] = { action = buf.code_action, opts = { buffer = buffer } },
        ["<leader>h"] = { action = buf.hover, opts = { buffer = buffer } },
        ["<leader>r"] = { action = buf.rename, opts = { buffer = buffer } },
        ["gd"] = { action = buf.definition, opts = { buffer = buffer } },
        ["<leader>ih"] = {
          action = function()
            if client:supports_method("textDocument/inlayHint") or client.server_capabilities.inlayHintProvider then
              show_ih = not show_ih
              vim.lsp.inlay_hint.enable(show_ih, { bufnr = buffer })
            else
              vim.notify("Inlay hints are unsupported by this LSP")
            end
          end,
          opts = { desc = "Toggle [I]nlay [H]ints", buffer = buffer },
        },
      })
    end

    for lsp, opts in pairs(lsps) do
      opts.on_attach = on_attach
      opts.capabilities = {
        textDocument = {
          completion = {
            completionItem = {
              deprecatedSupport = true,
              documentationFormat = { "markdown", "plaintext" },
              insertTextModeSupport = { valueSet = { 1 } },
              labelDetailsSupport = true,
              resolveSupport = {
                properties = {
                  "documentation",
                  "detail",
                  "additionalTextEdits",
                  "command",
                  "data",
                },
              },
              tagSupport = { valueSet = { 1 } },
            },
            contextSupport = true,
          },
        },
      }

      vim.lsp.config(lsp, opts)
      vim.lsp.enable(lsp)
    end
  end,
})
