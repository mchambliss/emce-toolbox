---
name: machine-cleanup
description: Use only when the owner asks to clean up the machine, never unprompted.
---

# Machine cleanup

Find what agent sessions left behind, sort it by safety, propose what to remove,
and clean up in six steps:

1. Find the sessions in use.
2. Survey the machine.
3. Sort what you found.
4. Propose, and wait for approval.
5. Clean up what the owner approved.
6. Report.

## Rules

- **The survey only reads.** Remove, stop or change nothing before the owner
  approves the proposal.
- **Sessions come first.** Anything a running or paused session may use goes on
  the don't-touch list, however old or stale it looks.
- **Prove each claim.** A name, a folder's date or a size is a clue, not proof;
  check what uses an item before calling it stale or orphaned.
- **Use the reversible way.** Use `git branch -d` over `-D`, the Trash over
  `rm`, and each tool's own delete command over deleting its files.
- **Stop only what agents started.** Never stop the owner's apps or services.
- **Use the tools that are there.** Skip a check when its tool isn't installed,
  and note it in the report. Commands below are examples; use the equivalent
  for this OS and toolset.
- **Take no outward action without approval.** Don't push, rewrite history or
  touch a remote unless the owner approved that exact action.

## Standing don't-touch list

- **Release branches in the emce-toolbox repository.** For each top-level
  `<harness>/` holding `<harness>/plugin` and `<harness>/build.toml`,
  `tools/release` builds onto the `branch` in `build.toml`, or `<harness>` when
  unset. They never merge into main; check every `<harness>/build.toml` and
  never propose removing them.
- **Unfinished builds.** Run `build-status` in each repository's main checkout.
  Each build it lists keeps its worktree, branch and `.toolbox/` folder, and the
  review conversations its ledger names.
- **Local decisions file:**
  `${XDG_CONFIG_HOME:-$HOME/.config}/emce-toolbox/machine-cleanup.md`. Read it
  when it exists; every item in that Markdown list stays on the don't-touch
  list.
- Anything the owner tells you to keep during the session.

## Step 1: Find the sessions in use

Before the survey, find every agent session that is running or could be
resumed, and what each one uses:

- **Running agents.** Coding-agent and CLI-harness processes across all
  installed harnesses, plus standalone tools such as opencode, cursor-agent and
  aider.
- **Session hosts.** Sessions and panes in terminal multiplexers and session
  hosts that keep sessions alive after a window closes (tmux, screen, zellij,
  herdr, Rex).
- **Recent transcripts.** For each installed harness, find all of its session
  and transcript folders: look for hidden folders in `$HOME`, or folders under
  its plain name in `~/.config` and `~/.local/share`, holding projects,
  sessions, archived sessions, conversations or agent artifact folders. A
  harness's sessions may sit across multiple sibling folders (such as desktop,
  CLI and editor variants) inside a folder named after another product of the
  same maker — check every matching folder, not just the first. Confirm you
  found transcripts for every installed harness, and report any installed
  harness where you found none.

A session is **in use** if it is running or its transcript changed in the last
48 hours, including this session (keep its working folder, scratch folder and
transcript). For each one:

- Note its working folder and branch.
- Search its transcript for names of items you may propose removing
  (simulators, emulators, containers, volumes, VMs, branches, ports, paths);
  each match goes on the don't-touch list.
- Read its last message to see whether its work is finished. Note that in the
  proposal, but keep it on the don't-touch list.

## Step 2: Survey the machine

For each item, record what it is, its size, last real use, owning project or
session, and evidence.

### Disk

- Free space on each volume.
- External and secondary volumes: list them, and don't propose removals there
  without asking (assume they are the owner's).

### Processes, ports and services

- Leftover dev servers, watchers, test runners, bundlers and headless browsers
  (node, bun, deno, python, ruby, Java and Gradle daemons, cargo, go, vite,
  Playwright, Puppeteer).
- Listening TCP ports, mapped to their process and project.
- Orphans: processes with parent PID 1 whose working folder is a project or
  deleted worktree.
- Idle device bridges, such as an adb server with no devices attached.
- Background services a session added: `~/Library/LaunchAgents`, systemd user
  units, cron, `brew services` and pm2.

### Containers

For Docker, Podman or nerdctl:

- Stopped containers, and running containers from test or review stacks; check
  compose labels (`docker inspect NAME`) for the project and compose file.
- Unused anonymous and named volumes (`docker system df -v` gives sizes).
- Untagged images, superseded tags, and images only a removed container used.
- Build cache.

### Virtual machines

Check every installed tool (OrbStack, Colima, Lima, Rancher Desktop, Podman
machine, Multipass, Tart, UTM, Parallels, VMware, VirtualBox, Vagrant, libvirt)
for each VM's state, disk size and last use, plus image caches (Tart cache,
Vagrant boxes, libvirt images). Some tools store VMs in multiple homes — for
Tart, check extra `TART_HOME` folders with `TART_HOME=DIR tart list`.

### Simulators and emulators

- **Apple simulators (macOS):** devices, unavailable devices, and runtimes
  (`xcrun simctl runtime list -v`, especially betas and duplicates). Measure
  each device in `~/Library/Developer/CoreSimulator/Devices` (folder size, name
  in `device.plist`).
- **Android:** virtual devices in `~/.android/avd`, running emulators, and SDK
  system images, NDKs and build tools (`$ANDROID_HOME`, `~/Library/Android/sdk`
  on macOS, `~/Android/Sdk` on Linux). System images no remaining AVD uses can
  go with it.
- If a device is named after a project or worktree, check the project's scripts
  to see whether they recreate it when missing (low cost to remove).

### Git

Check every repository in development folders (`~/Development`, `~/code`,
`~/src`, `~/projects`; ask if none exist):

- **Worktrees:** linked worktrees, stale records
  (`git worktree prune --dry-run`), and in-repo folders such as `.worktrees`
  and hidden harness worktree folders. Check unpushed commits and merge status.
  Run `git status --short --ignored --untracked-files=normal` in each worktree.
  Check changes and look inside untracked and ignored folders. Removing a
  worktree silently deletes ignored files. Flag irreplaceable ones such as
  `.env` or local databases as Probable.
- **Merged branches:** `git merge-base --is-ancestor BRANCH main` proves a
  normal merge. For possible squash merges, treat `git cherry main BRANCH` as a
  clue only (it compares individual commit patches, ignoring whitespace changes
  and missing multi-commit squashes); verify the branch's combined changes
  against `main` (`git diff main...BRANCH` or a simulated merge tree) before
  calling it merged. Also look for branches whose upstream is `[gone]`, and
  check whether each is merged, since the remote branch may have been deleted
  without a merge.
- **Unmerged branches:** count commits not in main, last commit date, and
  whether pushed.
- Stashes, and untracked agent output at the repo root (reviews, plans,
  archives, logs).

### Build output and dependencies

- Inside projects: `node_modules`, `target`, `dist`, `build`, `out`, `.build`,
  `.next`, `.turbo`, `.gradle`, `.cxx`, `.venv`, `__pycache__`, `Pods`,
  `DerivedData`, `coverage`, playwright-report and test-results. Focus on large
  folders, inactive projects, and old worktrees.
- Xcode (macOS): `DerivedData` and old OS versions in `iOS DeviceSupport`. Keep
  `Archives` (needed for crash reports).

### Caches

Usually low value because they rebuild; measure in groups:

- Package managers: pnpm, npm, yarn, bun, pip, uv, poetry, cargo, Go, Gradle,
  Maven, CocoaPods, SwiftPM, Homebrew.
- Toolchains: rustup, mise, asdf (old unused versions are Probable).
- Test browsers: Playwright, Puppeteer.
- `~/Library/Caches` (macOS) and `~/.cache`.

### Agent files

- Transcripts for folders that no longer exist (read `cwd` inside the
  transcript, not the folder name).
- Growing harness data: archived sessions, log databases, conversation
  histories, agent artifact or brain folders.
- Scratch and temp folders: `/tmp`, `$TMPDIR`, harness scratch folders, spare
  or probe workspaces.
- Diagnostic leftovers: process samples, core dumps (`/cores` on macOS,
  `coredumpctl` on Linux), crash logs.

### Other places

- Mounted installer and disk images.
- The Trash (`~/.Trash` on macOS, `~/.local/share/Trash` on Linux); its space
  returns only when emptied.

## Traps

Each of these has led to a wrong proposal before:

- **A suffix can mean "in use".** A volume or simulator like `project-3237258f`
  may use a hash of the main checkout's path as a live cache. Check the
  project's scripts before calling it stale.
- **A folder's date lags its contents.** Directory mtime updates only when
  entries are added or removed. Check the newest file inside:
  `find DIR -newermt DATE | head`.
- **Transcript folder names lose information.** Harnesses encode `/` as `-`, so
  machine/cleanup looks like machine-cleanup and live projects look orphaned.
  Read `cwd` inside the transcript instead.
- **A branch can be merged but refuse `-d`.** Git refuses when the remote
  tracking branch is behind, even if main has every commit. Verify it is an
  ancestor of main, then `-D` loses nothing.
- **Container and VM space comes back late.** VM-backed tools (Docker Desktop,
  OrbStack, etc.) keep a disk image that may not shrink straight away after
  deleting images.

## Step 3: Sort what you found

- **Obvious.** No value, nothing uses it, nothing lost that can't be recreated
  (merged branches, stopped test containers, unused anonymous volumes, untagged
  images, stopped throwaway test VMs, stale worktree records).
- **Probable.** Likely unneeded, but removing it loses something (unmerged
  commits, named volume data, session history) or causes a slow rebuild. State
  what would be lost.
- **Low value / ignore.** Self-rebuilding caches and build output, and things
  worth keeping. Give only group totals, not individual items.
- **Don't touch.** In use by a running or paused session, a service the owner
  uses, on the standing don't-touch list, or the owner's own data. List briefly
  so the owner sees you found them.

## Step 4: Propose, and wait for approval

- Lead with free disk space and how much each group would free.
- Tables for Obvious and Probable: item, size, why (plus what would be lost for
  Probable).
- Short lists for Low value (totals) and Don't touch (names).
- Ask which items to remove, then wait.

## Step 5: Clean up

- **Check again first.** Just before each removal, confirm nothing has started
  using the item since the survey (a paused session may have resumed). Repeat
  the worktree status check before removal. Stop if it reveals new data.
- **Go in order:** processes, containers, VMs, files.
- **Remove only approved items.** Use each tool's own targeted delete command
  (such as `git branch -d`, `git -c status.showUntrackedFiles=normal worktree remove`,
  `docker rm`, `docker rmi`, `docker volume rm NAME`, `orb delete`,
  `tart delete`, `xcrun simctl delete`, `avdmanager delete avd`,
  `sdkmanager --uninstall`), and read `--help` when a flag changes what a
  command removes. Never run a prune command unless the owner approved
  everything it would remove.
- **Move ordinary files to the Trash** instead of deleting them (`trash` on
  macOS, `gio trash` or trash-put on Linux). If the safe delete or Trash
  command isn't available, skip the item and report it rather than falling back
  to `rm`.
- **Record each non-ancestor branch's commit ID** before deleting it (including
  squash-merged and unmerged branches) so it can be restored.
- **Stop when something fails** or an assumption turns out wrong. Leave that
  item, don't work around it, and report it (for example, if a push is refused,
  keep its worktree).

## Step 6: Report

- What you removed, with sizes.
- What you skipped, and why.
- Free space before and after, noting how much waits in the Trash and that
  container and VM space may come back later.
- Commit IDs of deleted non-ancestor branches.
- Decisions the owner made; offer to add lasting ones to the local decisions
  file, creating it and its parent folder as a Markdown list when it doesn't
  exist yet.
