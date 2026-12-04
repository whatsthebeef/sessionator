-- Reviewing a glob's branch: all its changes (diffview) and its PR (octo). Keys under ,o

-- The remote's default branch (origin/main)
local function base_ref()
  local head = vim.fn.systemlist({ "git", "symbolic-ref", "--short", "refs/remotes/origin/HEAD" })[1]
  if vim.v.shell_error == 0 and head ~= nil and head ~= "" then
    return head
  end
  for _, ref in ipairs({ "origin/main" }) do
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

-- Generations: each reopen of a glob gets a new PR with the same head (the glob's ID). GitHub keeps every
-- PR's commits at refs/pull/<n>/head after the branch is gone; they're fetched to refs/look/<id>/<n>.
-- The worktree stays on the latest head (the live branch, or the latest PR's head when merged), so the
-- files on disk are always the whole glob as it is now while ,og shows one PR's changes as they were.

local function toplevel()
  return vim.fn.systemlist({ "git", "rev-parse", "--show-toplevel" })[1]
end

-- The glob this worktree is for: sstor records it in .slop/glob; else the branch or worktree name
local function glob_id()
  local root = toplevel()
  for _, dir in ipairs({ ".slop", ".sstor" }) do
    local ok, lines = pcall(vim.fn.readfile, root .. "/" .. dir .. "/glob")
    if ok and lines[1] ~= nil and lines[1] ~= "" then
      return lines[1]
    end
  end
  local branch = vim.fn.systemlist({ "git", "branch", "--show-current" })[1] or ""
  return branch:match("^(s%d+[ftbh]%d+)$") or root:match("%-(s%d+[ftbh]%d+)$")
end

-- The PR on show (,og, ,on, ,oN): { number, ref, base, index, view } (base: where its branch last took in
-- the base branch; index: its place in the glob's PRs, oldest first; view: its diffview)
local picked = nil
-- The glob's PRs, oldest first: { id, list }. Listed once; ,og lists them again
local prs_cache = nil

local function fetch_pr(id, number)
  local ref = "refs/look/" .. id .. "/" .. number
  vim.fn.system({ "git", "fetch", "-q", "origin", "+refs/pull/" .. number .. "/head:" .. ref })
  if vim.v.shell_error ~= 0 then
    vim.notify("Could not fetch PR #" .. number, vim.log.levels.ERROR)
    return nil
  end
  local base = vim.fn.systemlist({ "git", "merge-base", base_ref(), ref })[1]
  if vim.v.shell_error ~= 0 or base == nil or base == "" then
    vim.notify("No merge base for PR #" .. number, vim.log.levels.ERROR)
    return nil
  end
  return { number = number, ref = ref, base = base }
end

-- The glob's PRs, oldest first
local function glob_prs(id)
  local out = vim.fn.system({ "gh", "pr", "list", "--head", id, "--state", "all", "--limit", "100",
    "--json", "number,state,title,mergedAt,changedFiles" })
  if vim.v.shell_error ~= 0 then
    vim.notify("gh pr list failed: " .. out, vim.log.levels.ERROR)
    return nil
  end
  -- A PR with no changes (a discarded attempt holding only the `<id>: start` commit) would open an empty diff
  local prs = vim.tbl_filter(function(pr) return (pr.changedFiles or 0) > 0 end, vim.json.decode(out))
  table.sort(prs, function(a, b) return a.number < b.number end)
  return prs
end

-- The glob's PRs (listed again when refresh), or nil when there are none (quiet: without saying so)
local function load_prs(refresh, quiet)
  local id = glob_id()
  if id == nil then
    vim.notify("Not a glob's worktree", vim.log.levels.ERROR)
    return nil
  end
  if refresh or prs_cache == nil or prs_cache.id ~= id then
    local list = glob_prs(id)
    if list == nil then return nil end
    prs_cache = { id = id, list = list }
  end
  if #prs_cache.list == 0 then
    if not quiet then vim.notify(id .. " has no PRs with changes", vim.log.levels.WARN) end
    return nil
  end
  return prs_cache
end

-- Fetch the index'th PR (and the newest, for the ,ot pane) and make it the picked one
local function select_pr(cache, index)
  local info = cache.list[index]
  local pr = fetch_pr(cache.id, tostring(info.number))
  if pr == nil then return nil end
  local newest = cache.list[#cache.list]
  if newest.number ~= info.number then fetch_pr(cache.id, tostring(newest.number)) end
  pr.index = index
  picked = pr
  return pr
end

-- The index'th PR's changes, as they were (both sides are commits, not the working tree), in place of the
-- previous PR's diffview, with the ,ot pane below
local function show_pr(cache, index)
  local prev = picked and picked.view
  local pr = select_pr(cache, index)
  if pr == nil then return end
  if prev and vim.api.nvim_tabpage_is_valid(prev.tabpage) then
    vim.api.nvim_set_current_tabpage(prev.tabpage)
    if require("diffview.lib").get_current_view() == prev then vim.cmd("DiffviewClose") end
  end
  -- once diffview's tab and windows exist: remember the view and open the pane
  vim.api.nvim_create_autocmd("User", {
    pattern = "DiffviewViewOpened",
    once = true,
    callback = function()
      pr.view = require("diffview.lib").get_current_view()
      vim.schedule(function() vim.cmd("ReviewTrackOpen") end)
    end,
  })
  -- which PR this is goes in the pane's winbar, not a message (a long one stops on "Press ENTER" at startup)
  local info = cache.list[index]
  pr.label = string.format("PR #%d (%d of %d, %s)", info.number, index, #cache.list, info.state:lower())
  vim.cmd("DiffviewOpen " .. pr.base .. ".." .. pr.ref)
end

-- ,og: the glob's oldest PR (the PRs are listed again); with a number, that PR. ! says nothing when there
-- are no PRs (sstor --look)
vim.api.nvim_create_user_command("ReviewGlobPR", function(opts)
  local cache = load_prs(true, opts.bang)
  if cache == nil then return end
  local index = 1
  if opts.args ~= "" then
    index = nil
    for i, info in ipairs(cache.list) do
      if tostring(info.number) == opts.args then index = i end
    end
    if index == nil then
      vim.notify("#" .. opts.args .. " is not one of " .. cache.id .. "'s PRs", vim.log.levels.ERROR)
      return
    end
  end
  show_pr(cache, index)
end, { nargs = "?", bang = true })

-- ,on / ,oN: the next (newer) or previous (older) PR; the oldest when none is on show
local function step_pr(delta)
  local cache = load_prs(false)
  if cache == nil then return end
  if picked == nil then return show_pr(cache, 1) end
  local index = picked.index + delta
  if index < 1 or index > #cache.list then
    vim.notify("Already on the " .. (delta > 0 and "newest" or "oldest") .. " PR", vim.log.levels.INFO)
    return
  end
  show_pr(cache, index)
end
vim.api.nvim_create_user_command("ReviewGlobPRNext", function() step_pr(1) end, {})
vim.api.nvim_create_user_command("ReviewGlobPRPrev", function() step_pr(-1) end, {})

-- The picked PR's commits, one at a time (the oldest PR when none is picked)
vim.api.nvim_create_user_command("ReviewGlobPRCommits", function()
  local pr = picked
  if pr == nil then
    local cache = load_prs(false)
    pr = cache and select_pr(cache, 1) or nil
  end
  if pr then vim.cmd("DiffviewFileHistory --range=" .. pr.base .. ".." .. pr.ref) end
end, {})

-- The repo path of the file you're on: diffview's current entry, else the buffer's file (root: the repo's top level)
local function current_path(root)
  local ok, lib = pcall(require, "diffview.lib")
  local view = ok and lib.get_current_view() or nil
  local file = view and view.infer_cur_file and view:infer_cur_file() or nil
  if file then return file.path end
  if vim.bo.buftype ~= "" then return nil end
  local full = vim.fn.expand("%:p")
  root = (root or toplevel()) .. "/"
  return full:sub(1, #root) == root and full:sub(#root + 1) or nil
end

-- What later generations did to the current file since the picked PR: its head vs the working tree.
-- For a merged PR this also has other globs' changes to the file from the base branch in between.
vim.api.nvim_create_user_command("ReviewSince", function()
  if picked == nil then
    vim.notify("Pick a PR with ,og first", vim.log.levels.WARN)
    return
  end
  local path = current_path()
  if path == nil or path == "" then
    vim.notify("No file to compare", vim.log.levels.WARN)
    return
  end
  vim.cmd("DiffviewOpen " .. picked.ref .. " -- " .. vim.fn.fnameescape(path))
end, {})

-- Every merged generation at a glance: the glob's squash commits on the base branch
vim.api.nvim_create_user_command("ReviewGenerations", function()
  local id = glob_id()
  if id == nil then
    vim.notify("Not a glob's worktree", vim.log.levels.ERROR)
    return
  end
  vim.cmd("DiffviewFileHistory --range=" .. base_ref() .. " --grep=^" .. id .. ":")
end, {})

-- The PR on show (,og, ,on, ,oN); else the current branch's PR; else the glob's latest PR
vim.api.nvim_create_user_command("ReviewPR", function()
  local number = picked and picked.number or nil
  if number == nil then
    number = vim.fn.systemlist({ "gh", "pr", "view", "--json", "number", "-q", ".number" })[1]
    if vim.v.shell_error ~= 0 or number == "" then number = nil end
  end
  if number == nil then
    local id = glob_id()
    local prs = id and glob_prs(id) or nil
    number = prs and #prs > 0 and tostring(prs[#prs].number) or nil
  end
  if number == nil then
    vim.notify("No PR for this branch", vim.log.levels.ERROR)
    return
  end
  vim.cmd("Octo pr edit " .. number)
end, {})

-- A bottom pane showing the current file at the glob's latest PR head. It follows the file you're on and
-- joins the diff, so it scrolls with the other windows and colours what differs. In diffview it joins
-- diffview's two windows (a 3-way diff); elsewhere it diffs against the one file window you're in.
local track = { win = nil, buf = nil, ref = nil, root = nil, path = nil, diffed = nil }
local track_group = "ReviewTrack"

-- The newest fetched PR head (refs/look/<id>/<n>), else HEAD
local function latest_pr_ref()
  local id = glob_id()
  local best, ref = -1, nil
  if id then
    for _, r in ipairs(vim.fn.systemlist({ "git", "for-each-ref", "--format=%(refname)", "refs/look/" .. id .. "/" })) do
      local n = tonumber(r:match("/(%d+)$"))
      if n and n > best then best, ref = n, r end
    end
  end
  return ref or "HEAD"
end

-- The file on screen and whether it's in diffview: diffview's open file (not the one under the panel's
-- cursor, so the pane matches the diff), else the buffer's file
local function shown_path()
  local ok, lib = pcall(require, "diffview.lib")
  local view = ok and lib.get_current_view() or nil
  if view then
    local panel = view.panel
    local file = panel and (panel.cur_file or (panel.cur_item and panel.cur_item[2])) or nil
    return file and file.path or nil, true
  end
  return current_path(track.root), false
end

-- Outside diffview: diff the pane against win only, taking the previous file window out of the diff
local function diff_with(win)
  if track.diffed == win then return end
  if track.diffed and vim.api.nvim_win_is_valid(track.diffed) then
    vim.api.nvim_win_call(track.diffed, function() vim.cmd("diffoff") end)
  end
  track.diffed = win
end

local function refresh_track()
  if not (track.win and vim.api.nvim_win_is_valid(track.win)) then return end
  local cur = vim.api.nvim_get_current_win()
  if cur == track.win or vim.api.nvim_win_get_tabpage(track.win) ~= vim.api.nvim_get_current_tabpage() then return end
  local path, in_diffview = shown_path()
  if path == nil then return end
  local changed = false
  if not in_diffview then
    if vim.api.nvim_win_get_config(cur).relative ~= "" then return end
    if track.diffed ~= cur then changed = true end
    diff_with(cur)
    if not vim.wo[cur].diff then
      vim.api.nvim_win_call(cur, function() vim.cmd("diffthis") end)
      changed = true
    end
  end
  if path ~= track.path then
    track.path = path
    local lines = vim.fn.systemlist({ "git", "-C", track.root, "show", track.ref .. ":" .. path })
    if vim.v.shell_error ~= 0 then lines = { "(" .. path .. " is not in " .. track.ref .. ")" } end
    vim.bo[track.buf].modifiable = true
    vim.api.nvim_buf_set_lines(track.buf, 0, -1, false, lines)
    vim.bo[track.buf].modifiable = false
    -- with the buffer: some extensions (.ts: TypeScript or Qt XML) are told apart by their contents
    vim.bo[track.buf].filetype = vim.filetype.match({ filename = path, buf = track.buf }) or ""
    -- in the ,og diffview: which PR is above, then what the pane shows
    local above = in_diffview and picked and picked.label
      and picked.view == require("diffview.lib").get_current_view() and (picked.label .. " above · below: ") or ""
    vim.wo[track.win].winbar = above .. (track.ref:gsub("^refs/look/[^/]+/", "PR #")) .. "  " .. path
    changed = true
  end
  if not vim.wo[track.win].diff then
    vim.api.nvim_win_call(track.win, function() vim.cmd("diffthis") end)
    changed = true
  end
  if changed then vim.cmd("diffupdate") end
end

local function close_track()
  pcall(vim.api.nvim_del_augroup_by_name, track_group)
  diff_with(nil)
  if track.win and vim.api.nvim_win_is_valid(track.win) then
    vim.api.nvim_win_close(track.win, true)
  end
  track.win, track.buf = nil, nil
end

-- Open the pane in the current tab (closing it wherever it was)
local function open_track()
  close_track()
  track.root, track.ref, track.path = toplevel(), latest_pr_ref(), nil
  local from = vim.api.nvim_get_current_win()
  vim.cmd("botright new")
  vim.cmd("resize +" .. 10)
  track.win, track.buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
  vim.bo.buftype, vim.bo.bufhidden, vim.bo.swapfile = "nofile", "wipe", false
  vim.api.nvim_set_current_win(from)
  -- the autocmds live only while the pane is open; closing it any way (,ot, :q, closing diffview) removes them
  local group = vim.api.nvim_create_augroup(track_group, { clear = true })
  vim.api.nvim_create_autocmd({ "BufEnter", "WinEnter", "CursorMoved" }, {
    group = group,
    callback = function() vim.schedule(refresh_track) end,
  })
  -- diffview swapping the file in its windows (the focus may stay in its file panel)
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "DiffviewDiffBufWinEnter",
    callback = function() vim.schedule(refresh_track) end,
  })
  vim.api.nvim_create_autocmd("WinClosed", {
    group = group,
    pattern = tostring(track.win),
    callback = function() vim.schedule(close_track) end,
  })
  refresh_track()
end

-- ,ot: close the pane if it's in this tab, else open it here
vim.api.nvim_create_user_command("ReviewTrack", function()
  if track.win and vim.api.nvim_win_is_valid(track.win)
      and vim.api.nvim_win_get_tabpage(track.win) == vim.api.nvim_get_current_tabpage() then
    close_track()
  else
    open_track()
  end
end, {})
vim.api.nvim_create_user_command("ReviewTrackOpen", open_track, {})

local map = vim.keymap.set
map('n', ',oo', ':ReviewChanges<CR>', { desc = 'Review: all branch changes vs base' })
map('n', ',oh', ':ReviewCommits<CR>', { desc = 'Review: branch commits' })
map('n', ',of', ':ReviewFile<CR>', { desc = 'Review: branch commits to this file' })
map('n', ',oq', ':DiffviewClose<CR>', { desc = 'Review: close diff view' })
map('n', ',op', ':ReviewPR<CR>', { desc = 'PR: comments, reviews and approvals (the ,og pick, else the branch\'s)' })
map('n', ',og', ':ReviewGlobPR<CR>', { desc = 'Review: the glob\'s oldest PR\'s changes (,on / ,oN: newer / older PR)' })
map('n', ',on', ':ReviewGlobPRNext<CR>', { desc = 'Review: the next (newer) PR\'s changes' })
map('n', ',oN', ':ReviewGlobPRPrev<CR>', { desc = 'Review: the previous (older) PR\'s changes' })
map('n', ',oH', ':ReviewGlobPRCommits<CR>', { desc = 'Review: the picked PR\'s commits' })
map('n', ',ol', ':ReviewSince<CR>', { desc = 'Review: this file from the picked PR to the latest' })
map('n', ',oG', ':ReviewGenerations<CR>', { desc = 'Review: the glob\'s squash commits on the base branch' })
map('n', ',ot', ':ReviewTrack<CR>', { desc = 'Review: bottom pane diffing this file against the latest PR head (toggle; ,og opens it)' })
-- Comments in review mode stay pending (only you see them) until ,os submits them
map('n', ',or', ':Octo review<CR>', { desc = 'PR: start or resume a review' })
map('n', ',oc', ':Octo review comments<CR>', { desc = 'PR: pending review comments' })
map('n', ',os', ':Octo review submit<CR>', { desc = 'PR: submit the review' })
map('n', ',ok', ':Octo pr checks<CR>', { desc = 'PR: checks' })
