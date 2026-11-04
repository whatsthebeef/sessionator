# sessionator

Dotfiles and the `sstor` script, which runs one tmux session and git worktree per slop glob.

## sstor and globs

- **Every glob gets a worktree and a session.** `sstor --glob <id>` / `sstor --new "<prompt>"` pick up
  (or create) a glob, make its worktree at `~/dev/<project>__worktrees/<project>-<id>` on the glob's
  branch (a plain `git worktree add`) and open the glob's tmux session. A worktree that already
  exists is reused (`slop pick-up` and `slop init` in it) and runs `claude --continue`. A new one
  runs `slop work <id>` in the claude window, which picks the glob up, installs the agent set and
  carries on the routine's cloud session when it's yours (else a fresh `/run-glob`, or the Needs
  you prompt). `sstor --glob <id> --teleport` insists on the cloud session. There is no way to skip the
  worktree or the session: to work on a glob in a plain checkout, use the slop CLI directly
  (`slop work <id>`). `--env <name>` sets the glob's environment; with `--deploy` it deploys there
  instead (`.sstor/deploy.sh <env>`, with `SLOP_ENV` set). A conflict with the base branch or a
  stuck run is handled the same way: `sstor --glob <id>`, and Claude merges the base in the session.
- **Looking at a glob.** `sstor --look <id>` opens the same worktree and session as `--glob`, with the
  same windows, but never picks the glob up: its run, implementer and status stay as they are. A
  new worktree runs `slop work --look <id>` in the claude window (a plain Claude session to ask
  about the glob, no `/run-glob`); a reused one continues its conversation. The review keys in the
  editor (`,oo`, `,op`, below) show the changes and the PR. It takes no `--env` or `--teleport`.
- **One glob per instance.** The glob ID is recorded in `<worktree>/.sstor/glob`, and a Claude Code
  PreToolUse hook (`scripts/sstor_glob_guard.py`, installed into the instance's
  `.claude/settings.local.json` by `sstor init`) blocks `git checkout`, `git switch` and
  `git worktree add` to another glob's branch. Start other work with `sstor --glob <other>`. The
  hook does nothing where `.sstor/glob` is absent (routines, plain checkouts).
- `--ready`, `--checkpoint`, `--merge` and `--derge` fail fast: they stop at once, saying where the
  glob's branch is checked out (`git worktree list`), when the worktree isn't on the glob's branch
  or Claude isn't running in the `<session>:claude` window, instead of waiting for a `/finalise`
  marker that won't come.
- `sstor --checkpoint` (for a super): `/finalise`, slop's merge-and-continue (printed as not
  available yet until slop provides it, s15f3), then merge `origin/<base>` into the glob branch and
  push.

- **Local servers.** The board's local-run spec (`{ "build"?, "launch" }`, board data in slop) reaches
  the checkout as `.sstor/local-run.json` through `slop init`. A new session's server window runs
  `build && launch` with `SLOP_GLOB`, `SLOP_ENV`, `SLOP_BOARD`, `SLOP_WORKTREE` and `SLOP_URL_FILE`
  set. sstor does no port handling: the launch script picks its ports (`scripts/sstor-port <base>`
  prints the first free one) and writes its URL to `$SLOP_URL_FILE` (`.sstor/.url`). The old
  `SERVER_BUILD`/`SERVER_CMD`/`PORT_BASE`/`SERVER_URL_TEMPLATE` keys in `.slop/slop.conf` (or `.sstor/sstor.conf` in a checkout that hasn't moved) still work
  for one release, with a deprecation warning, only when `.sstor/local-run.json` is absent.

- **AWS profiles.** `scripts/sstor-aws <profile> [<env>]` sets `AWS_PROFILE` (and `PL_ENV` when there is an
  environment) and runs `aws sso login` (in the browser) only when the profile's session has expired. With the
  `sstor-aws` shell function from `.bash_profile` it applies the exports itself; otherwise use
  `eval "$(sstor-aws <profile> [<env>])"` or `. sstor-aws <profile> [<env>]`. `<env>` defaults to `$SLOP_ENV`.
  `sstor-aws --env <env>` takes the profile from the checkout's `.slop/aws.conf`, for example:
  ```
  default=my-nonprod-profile
  explicit=prod
  prod=my-prod-profile
  ```
  `prod` and the environments listed under `explicit=` never fall back to `default`. When the
  checkout has this file, a new session with an environment gets both variables for it.

Run `sstor --help` for every option.

## Reviewing a glob in nvim

`nvim/lua/config/review.lua` (with diffview.nvim and octo.nvim from `nvim/lua/plugins/review.lua`) shows
everything a session has done on the glob's branch and the PR around it. Octo needs `gh auth login`.

| Keys | Command | What |
| --- | --- | --- |
| `,oo` | `:ReviewChanges [base]` | Every change since the branch left the base (pushed, committed, staged, uncommitted); new files not yet added are named in a warning |
| `,oh` | `:ReviewCommits [base]` | The branch's commits, one at a time |
| `,of` | `:ReviewFile` | The branch's commits to the current file |
| `,oq` | `:DiffviewClose` | Close the diff view |
| `,op` | `:ReviewPR` | The branch's PR: description, comments, review threads, approvals |
| `,or` | `:Octo review` | Start or resume a review on the PR |
| `,oc` | `:Octo review comments` | Your pending review comments |
| `,os` | `:Octo review submit` | Submit the review. Until then its comments are pending: only you see them and slop doesn't get them |
| `,ok` | `:Octo pr checks` | The PR's checks |

The base defaults to the remote's default branch (`origin/HEAD`, else `origin/main` or `origin/master`).
