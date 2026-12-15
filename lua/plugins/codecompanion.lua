return {
  {
    "olimorris/codecompanion.nvim",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-treesitter/nvim-treesitter",
    },
    opts = {
      -- Configure your default LLM adapters here (defaults to Copilot if omitted)
      strategies = {
        chat = { adapter = "gemini" }, -- e.g., "anthropic", "openai", "gemini", "ollama", "copilot"
        inline = { adapter = "gemini" },
        agent = { adapter = "gemini" },
      },
      adapters = {
        http = {
          gemini = function()
            return require("codecompanion.adapters").extend("gemini", {
              env = {
                api_key = "GEMINI_API_KEY",
              },
              schema = {
                model = {
                  default = "gemini-3.5-flash-lite",
                  choices = {
                    ["gemini-4-hydrogen"] = { opts = { can_reason = true, has_vision = true } },
                    ["gemini-4-neon"] = { opts = { can_reason = true, has_vision = true } },
                    ["gemini-4-carbon"] = { opts = { can_reason = true, has_vision = true } },
                    ["gemini-3.5-flash-lite"] = { opts = { can_reason = true, has_vision = true } },
                  },
                },
              },
            })
          end,
          openai = function()
            return require("codecompanion.adapters").extend("openai", {
              env = {
                api_key = "OPENAI_API_KEY",
              },
              schema = {
                model = {
                  default = "gpt-6-luna",
                  choices = {
                    ["gpt-6.3-astra"] = { opts = { can_reason = true, has_vision = true } },
                    ["gpt-6.2-sol"] = { opts = { can_reason = true, has_vision = true } },
                    ["gpt-6.1-terra"] = { opts = { can_reason = true, has_vision = true } },
                    ["gpt-6-luna"] = { opts = { can_reason = true, has_vision = true } },
                  },
                },
              },
            })
          end,
        },
      },
    },
    keys = {
      { "<leader>aa", "<cmd>CodeCompanionActions<cr>", mode = { "n", "v" }, desc = "CodeCompanion Actions" },
      { "<leader>ac", "<cmd>CodeCompanionChat Toggle<cr>", mode = { "n", "v" }, desc = "CodeCompanion Toggle Chat" },
      { "<leader>ai", "<cmd>CodeCompanion<cr>", mode = { "n", "v" }, desc = "CodeCompanion Inline" },
      { "ga", "<cmd>CodeCompanionChat Add<cr>", mode = "v", desc = "Add selection to CodeCompanion Chat" },
    },
  },
}
