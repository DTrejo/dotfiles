# macOS disk cleanup checklist

Symptom that triggered this: menu bar apps (MeetingBar) silently quitting ~80s after launch, no crash report.
Cause: disk at 100% (741 MB free). macOS reclaims apps that declare `NSSupportsAutomaticTermination` / `NSSupportsSuddenTermination` first under resource pressure. Freed 0.7 GB → ~108 GB.

## 0. Diagnose

- [ ] `df -h /System/Volumes/Data` (the Data volume is the one that fills, not `/`)
- [ ] `du -xhd1 ~ | sort -rh | head -15` then drill into the top entries
- [ ] `du -sh ~/Library/{Containers,Application\ Support,Caches}/* | sort -rh | head`
- [ ] Check whether deletes go to Trash (e.g. `type rm`, Finder). Trashed files free nothing until Trash is emptied.

## 1. Docker / Colima (biggest win: ~62 GB)

Protect active projects first: prune keeps anything attached to a running container.

- [ ] Ask the user which projects are active; bring each up (`make up` or `docker compose up -d` in its repo)
- [ ] `docker system df`
- [ ] `docker system prune -a --volumes -f`
  - API ≥1.42: `--volumes` removes only anonymous volumes; named DB volumes (`*_postgres-data`) survive
  - Removes stopped containers + their images. Bring up anything you want kept first
  - Do NOT rely on multiple `--filter "label!=..."` to protect projects: they OR, not AND, and protect nothing
- [ ] Reclaim the VM disk on the host: `colima ssh -- sudo fstrim -av` (38 GB → 15 GB; prune alone does not shrink `~/.colima`)
- [ ] If using Colima, delete the stale Docker Desktop VM disk: `~/Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw` (was 39 GB)
  - Verify first: `pgrep -fl com.docker.backend` empty; `docker context ls` shows `colima *`

## 2. Language caches (rebuild on demand)

- [ ] Go: `go clean -cache -modcache` (16 GB → 145 MB)
- [ ] npm: `npm cache clean --force` (7.4 → 1.2 GB)
- [ ] Yarn: `yarn cache clean` (7.8 GB)
- [ ] uv: `uv cache clean` (19.9 GB)
- [ ] Homebrew: `brew cleanup --prune=all` (1.7 GB)

## 3. Ruby versions (~8.8 GB)

- [ ] `rbenv versions --bare`; `rbenv global`
- [ ] See which repos pin each version:
  `find <code-dirs> -maxdepth 4 -name .ruby-version -not -path "*/node_modules/*" -exec sh -c 'echo "$(cat "$1")  $1"' _ {} \; | sort`
- [ ] Uninstall EOL lines (check endoflife.date/ruby): `rbenv uninstall -f <ver>`. Reinstall later with `rbenv install <ver>` if a repo needs it

## 4. Finish

- [ ] Empty Trash, if anything went there
- [ ] `df -h /System/Volumes/Data`; keep ≥ 20 GB free
