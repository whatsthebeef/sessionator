-- Reviewing a glob's branch: all its changes (diffview) and its PR (octo). Keys under ,o

-- The remote's default branch (origin/main or origin/master)
local function base_ref()
  local head = vim.fn.systemlist({ "git", "symbolic-ref", "--short", "refs/remotes/origin/HEAD" })[1]
  if vim.v.shell_error == 0 and head ~= nil and head ~= "" then
    return head
  end
  for _, ref in ipairs({ "origin/main", "origin/master" }) do
    vim.fn.system({ "git", "rev-parse", "--verify", "--quiet", ref })
    if vim.v.shell_error == 0 then
      return ref
    end
  end
  return "main"
end

-- Where the branch left the base, so the diff shows only this branch's work
local function merge_base(base)
  local sha = vim.fn.systemlist({ "git", "merge-base", base, "HEAD" })[1]
  if vim.v.shell_error ~= 0 or sha == nil or sha == "" then
    vim.notify("No merge base with " .. base, vim.log.levels.ERROR)
    return nil
  end
  return sha
end

-- Every change since the branch left the base: pushed, committed, staged and uncommitted
vim.api.nvim_create_user_command("ReviewChanges", function(opts)
  local base = opts.args ~= "" and opts.args or base_ref()
  local sha = merge_base(base)
  if sha then
    -- a single rev compares it with the working tree
    vim.cmd("DiffviewOpen " .. sha)
    -- diffview lists untracked files only against the index, so name the new files it leaves out
    local untracked = vim.fn.systemlist({ "git", "ls-files", "--others", "--exclude-standard" })
    if vim.v.shell_error == 0 and #untracked > 0 then
      vim.notify("Not shown (new, not yet added): " .. table.concat(untracked, ", "), vim.log.levels.WARN)
    end
  end
end, { nargs = "?" })

-- The branch's commits, one at a time
vim.api.nvim_create_user_command("ReviewCommits", function(opts)
  local base = opts.args ~= "" and opts.args or base_ref()
  vim.cmd("DiffviewFileHistory --range=" .. base .. "..HEAD")
end, { nargs = "?" })

-- The branch's commits to the current file
vim.api.nvim_create_user_command("ReviewFile", function()
  vim.cmd("DiffviewFileHistory --range=" .. base_ref() .. "..HEAD %")
end, {})

-- The current branch's PR
vim.api.nvim_create_user_command("ReviewPR", function()
  local number = vim.fn.systemlist({ "gh", "pr", "view", "--json", "number", "-q", ".number" })[1]
  if vim.v.shell_error ~= 0 or number == nil or number == "" then
    vim.notify("No PR for this branch", vim.log.levels.ERROR)
    return
  end
  vim.cmd("Octo pr edit " .. number)
end, {})

local map = vim.keymap.set
map('n', ',oo', ':ReviewChanges<CR>', { desc = 'Review: all branch changes vs base' })
map('n', ',oh', ':ReviewCommits<CR>', { desc = 'Review: branch commits' })
map('n', ',of', ':ReviewFile<CR>', { desc = 'Review: branch commits to this file' })
map('n', ',oq', ':DiffviewClose<CR>', { desc = 'Review: close diff view' })
map('n', ',op', ':ReviewPR<CR>', { desc = 'PR: comments, reviews and approvals' })
-- Comments in review mode stay pending (only you see them) until ,os submits them
map('n', ',or', ':Octo review<CR>', { desc = 'PR: start or resume a review' })
map('n', ',oc', ':Octo review comments<CR>', { desc = 'PR: pending review comments' })
map('n', ',os', ':Octo review submit<CR>', { desc = 'PR: submit the review' })
map('n', ',ok', ':Octo pr checks<CR>', { desc = 'PR: checks' })
