return {
  -- diffview.nvim: every change on the branch, pushed or local, against the base
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewFileHistory", "DiffviewClose" },
    opts = {
      view = {
        default = { layout = "diff2_vertical" },
        file_history = { layout = "diff2_vertical" },
      },
      keymaps = {
        file_panel = {
          { "n", "<C-f>", function()
            local count = vim.api.nvim_win_get_height(0)
            vim.cmd("normal! " .. count .. "j")
          end, { desc = "Page down in file panel" } },
          { "n", "<C-b>", function()
            local count = vim.api.nvim_win_get_height(0)
            vim.cmd("normal! " .. count .. "k")
          end, { desc = "Page up in file panel" } },
        },
      },
      hooks = {
        diff_buf_read = function()
          vim.wo.wrap = false
        end,
      },
    },
  },
  -- octo.nvim: the branch's PR (comments, review threads, approvals, checks) through gh
  {
    "pwntester/octo.nvim",
    cmd = "Octo",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "ibhagwan/fzf-lua",
      "nvim-tree/nvim-web-devicons",
    },
    opts = {
      picker = "fzf-lua",
      use_local_fs = true,
      mappings_disable_default = true,
      mappings = {
        pull_request = {
          close_issue = { lhs = ",ox", desc = "close PR" },
          reopen_issue = { lhs = ",oX", desc = "reopen PR" },
          reload = { lhs = ",oR", desc = "reload PR" },
          open_in_browser = { lhs = ",ob", desc = "open PR in browser" },
          add_comment = { lhs = ",oa", desc = "add comment" },
          delete_comment = { lhs = ",od", desc = "delete comment" },
          react_hooray = { lhs = ",oP", desc = "react party" },
        },
        review_diff = {
          add_review_comment = { lhs = ",oa", desc = "add review comment" },
          add_review_suggestion = { lhs = ",oS", desc = "add review suggestion" },
          select_next_entry = { lhs = "]q", desc = "next changed file" },
          select_prev_entry = { lhs = "[q", desc = "prev changed file" },
          next_thread = { lhs = "]t", desc = "next review thread" },
          prev_thread = { lhs = "[t", desc = "prev review thread" },
          close_review_tab = { lhs = ",oq", desc = "close review tab" },
          toggle_files = { lhs = ",of", desc = "toggle file panel" },
          select_entry = { lhs = "<CR>", desc = "open file diff" },
          focus_files = { lhs = ",oF", desc = "focus file panel" },
        },
        file_panel = {
          select_entry = { lhs = "<CR>", desc = "open file diff" },
          next_entry = { lhs = "j", desc = "next file" },
          prev_entry = { lhs = "k", desc = "prev file" },
          select_next_entry = { lhs = "]q", desc = "open next file" },
          select_prev_entry = { lhs = "[q", desc = "open prev file" },
          focus_files = { lhs = ",oF", desc = "focus file panel" },
          toggle_files = { lhs = ",of", desc = "toggle file panel" },
          close_review_tab = { lhs = ",oq", desc = "close review tab" },
        },
      },
    },
  },
}
