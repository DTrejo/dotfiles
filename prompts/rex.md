# desired setup

- create a session per repo on which i have an open pr ([yourworkorg] only)
- and in each session , make one tab per pr, showing gh pr view’s output for the pr
- group all 1-PR per repos in one session to avoid rex’s 64 sessions per server limit

I may also set the session names based on my claude statusline which has info re ci status, comments, unpushed commits, whether it’s merged

# tips for ai

- Load the `rex` skill first (`rex __internal skill` prints the guide).
- List PRs: `gh search prs --author @me --state open --owner [yourworkorg] --json repository,number,title --limit 1000`. Skip repos outside [yourworkorg]. Clone missing repos into `~/repos` over HTTPS.
- Rex limits: 64 sessions per server, 64 tabs per session, 128 characters per session or tab label. Grouping the 1-PR repos into one `single-prs` session keeps the session count under 64.
- Session label = repo name. Tab label = `#<num> <full PR title>`. In `single-prs`, use `<repo> #<num> <full PR title>`.
- DON'T truncate session or tab titles. Use full names, up to Rex's 128-character limit. The sidebar cuts long names off on its own.
- Create a session with `rex new <repo> -c <dir> --window <label> ...`, then each further tab with `rex window new -s <session> <label> -c <dir> --focus=false ...`.
- Tab command: `--keep-open --interactive -- zsh -c 'GH_PAGER=cat gh pr view <num> --repo <owner/repo>; exec zsh -l'`. `--interactive` is required, because gh's auth comes from `.zshrc`.
- Always pass `-s <session>` to `rex window new`, `rex window close` and `rex capture`. Never pass an empty `-s`: without a session, tabs land in your own session.
- Match repo names exactly (`awk -F'\t' '$1==r'`), not with `grep -F`, which also matches substrings (`[repo]` also matches `[repo]-[suffix]`).
- zsh doesn't word-split `$ids`. Pass lists to rex with `xargs`.
- Tabs take a while to render, because 100+ interactive zsh shells start at once. When done, check that the tab count equals the PR count and that every tab's `rex capture` output isn't empty.
- Sidebar and other client actions (`rex -C <client> do session.refresh`) need the Rex app's Remote Control setting on (Settings → General). Ask the user to turn it on. Don't change it yourself.
- Statusline labels: `~/bin/statusline` (Ruby) finds the PR from the checked-out branch. To use its PR state, CI, unresolved threads and merged logic in labels, adapt `get_pr_state` and `get_unresolved_comment_count` to take `--repo owner/name` and a PR number. Labels are plain text, so drop the ANSI colors and keep the symbols (`✎N`, `🗨 N`, `✗ci`, draft/open/automerge/merged). Put the status before the title, and update labels with `rex session rename` / `rex window rename`.
