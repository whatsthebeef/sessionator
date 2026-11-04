return {
  -- diffview.nvim: every change on the branch, pushed or local, against the base
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewFileHistory", "DiffviewClose" },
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
      -- review diffs show the local files on the right, so you can jump to and edit the code
      use_local_fs = true,
    },
  },
}
