return {
  "snacks.nvim",
  opts = {
    scroll = {
      enabled = false,
      animate = {
        duration = { step = 10, total = 50 },
        easing = "linear",
      },
    },
    picker = {
      actions = {
        copy_diff = function(picker, item)
          item = item or picker:current()
          if not item then
            vim.notify("No snapshot selected", vim.log.levels.WARN)
            return
          end

          local text = item.diff_text
          if not text and item.preview_lines then
            text = table.concat(item.preview_lines, "\n")
          end
          if not text or text == "" then
            vim.notify("No diff available to copy", vim.log.levels.WARN)
            return
          end

          vim.fn.setreg("+", text)
          vim.fn.setreg('"', text)
          vim.notify(string.format("Copied diff for snapshot #%d to clipboard", item.snap.id), vim.log.levels.INFO)
        end,
      },
      win = {
        input = {
          keys = {
            ["<C-h>"] = { "<c-s-w>", mode = { "i" }, expr = true, desc = "delete word" },
            ["<C-BS>"] = { "<c-s-w>", mode = { "i" }, expr = true, desc = "delete word" },
            ["<C-y>"] = {
              function(p)
                require("util.file-reader").copy_selected_contents(p, true)
              end,
              mode = { "n", "i" },
            },
            ["<C-p>"] = {
              function(p)
                require("util.file-path").copy_selected_paths(p, true)
              end,
              mode = { "n", "i" },
            },
            ["<C-s>"] = {
              function(p)
                require("util.file-symbols").copy_selected_symbols(p, true)
              end,
              mode = { "n", "i" },
            },
            ["<C-d>"] = {
              "copy_diff",
              mode = { "n", "i" },
            },
          },
        },
      },
      sources = {
        explorer = {
          win = {
            list = {
              keys = {
                ["<C-y>"] = {
                  function(p)
                    require("util.file-reader").copy_selected_contents(p, false)
                  end,
                  mode = { "n", "i" },
                },
                ["<C-p>"] = {
                  function(p)
                    require("util.file-path").copy_selected_paths(p, false)
                  end,
                  mode = { "n", "i" },
                },
                ["<C-s>"] = {
                  function(p)
                    require("util.file-symbols").copy_selected_symbols(p, false)
                  end,
                  mode = { "n", "i" },
                },
                ["Z"] = function(picker)
                  require("util.snacks-util").expand_all_folders(picker)
                end,
                ["z"] = "explorer_close_all",
                ["L"] = function(picker)
                  require("util.snacks-util").expand_selected_folder(picker)
                end,
              },
            },
          },
        },
      },
    },
    notifier = {
      enabled = true,
      style = "compact",
      timeout = 2000,
      width = { min = 20, max = 50 },
      height = { min = 1, max = 5 },
      margin = { top = 0, right = 1, bottom = 0 },
      gap = 1,
    },
  },
}
