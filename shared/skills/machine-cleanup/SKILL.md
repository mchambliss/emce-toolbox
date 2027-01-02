---
name: machine-cleanup
description: Use only when the owner asks to clean up the machine, never unprompted. Surveys leftover processes, containers, VMs, simulators, worktrees, branches, build output, caches and transcripts, proposes what to remove, and removes only what the owner approves.
---

# Machine cleanup

Agent sessions leave things behind: running processes, containers, virtual
machines, simulators, worktrees, branches, build output and transcripts. Find
them, sort them by how safe they are to remove, and remove only what the owner
approves.

Follow these six steps in order:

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
- **Prove each claim.** A name, a folder's date or a size is a clue, not proof.
  Before calling something stale or orphaned, check what uses it. See "Traps"
  below.
- **Prefer the reversible way.** Use `git branch -d` over `-D`, the Trash over
  `rm`, and a tool's own delete command over deleting its files.
- **Stop only what agents started.** Never stop the owner's apps or services.
- **Use the tools that are there.** Skip a check when its tool isn't installed,
  and say so in the report. Every command below is an example; use the
  equivalent for this machine's OS and tools.
- **Take no outward action without approval.** Don't push, rewrite history or
  touch a remote unless the owner approved that exact action.

## Standing don't-touch list

- **The release branches in the emce-toolbox repository.** For each top-level
  folder `<harness>/` that holds `<harness>/plugin` and `<harness>/build.toml`,
  `tools/release` builds that harness's plugin onto the branch named by `branch`
  in `<harness>/build.toml`, or onto `<harness>` when `build.toml` sets no
  `branch`. Those release branches never merge into main, so they always look
  unmerged. Check every `<harness>/build.toml` in that repository and never
  propose removing any of those branches.
- **The owner's local decisions file:**
  `${XDG_CONFIG_HOME:-$HOME/.config}/emce-toolbox/machine-cleanup.md`. Read it
  when it exists; every item in that Markdown list stays on the don't-touch
  list.
- Anything the owner tells you to keep during the session.

## Step 1: Find the sessions in use

Before the survey, find every agent session that is running or could be
resumed, and what each one uses.

- **Running agents.** Look for running coding-agent and CLI-harness processes
  across all installed harnesses, as well as standalone agent tools such as
  opencode, cursor-agent and aider.
- **Session hosts.** Terminal multiplexers and session hosts keep sessions alive
  after their window closes. List the sessions and panes in each one you find,
  such as tmux, screen, zellij, herdr and Rex.
- **Recent transcripts.** Find each installed harness's session and transcript
  folders on this machine: look for hidden harness folders in `$HOME`,
  `~/.config` and `~/.local/share` holding projects, sessions, archived
  sessions, conversations or agent artifact folders.

A session is **in use** if it is running, or if its transcript changed in the
last 48 hours. For each one in use:

- Note its working folder and branch.
- Search its transcript for the names of things you may propose removing:
  simulators, emulators, containers, volumes, VMs, branches, ports and paths.
  Each match goes on the don't-touch list.
- Read its last message to learn whether its work is finished. Note that in the
  proposal, but the item stays on the don't-touch list.

The session you are running in is in use too. Keep its working folder, scratch
folder and transcript.

## Step 2: Survey the machine

For each item, record what it is, its size, when it was last really used, which
project or session made it, and the evidence.

### Disk

- Free space on each volume: `df -h`.
- List external and secondary volumes. Anything on them is the owner's unless
  they say otherwise, so list them but don't propose removals there without
  asking.

### Processes, ports and services

- Leftover dev servers, watchers, test runners, bundlers and headless browsers:
  node, bun, deno, python, ruby, Java and Gradle daemons, cargo, go, vite,
  Playwright or Puppeteer browsers.
- Listening ports: `lsof -nP -iTCP -sTCP:LISTEN`, or `ss -ltnp` on Linux. Map
  each port to its process and project.
- Orphans: processes whose parent is PID 1 and whose working folder is a project
  or a deleted worktree. Check the working folder with `lsof -p PID | grep cwd`,
  or `/proc/PID/cwd` on Linux.
- Idle device bridges, such as an adb server with no devices attached.
- Background services a session added: launchd agents in
  `~/Library/LaunchAgents`, systemd user units (`systemctl --user list-units`),
  cron, `brew services` and pm2.

### Containers

For Docker, Podman or nerdctl:

- Stopped containers, and running containers from test or review stacks. Check
  each container's compose labels with `docker inspect NAME` to find its project
  and compose file.
- Volumes: anonymous volumes nothing uses, and named volumes nothing uses.
  `docker system df -v` gives sizes.
- Images: untagged images, tags a newer build has replaced, and images only a
  removed container used.
- Build cache.

### Virtual machines

Check every virtualization tool on the machine, such as OrbStack, Colima, Lima,
Rancher Desktop, Podman machine, Multipass, Tart, UTM, Parallels, VMware,
VirtualBox, Vagrant and libvirt (`virsh list --all`). For each machine, record
its state, disk size and last use. Also check each tool's image cache, such as
Tart's cache, Vagrant boxes and libvirt images.

Some tools keep machines in more than one place. Tart, for example, uses
`TART_HOME`, so look for other Tart folders and list each one with
`TART_HOME=DIR tart list`.

### Simulators and emulators

- **Apple simulators (macOS only).** List devices with
  `xcrun simctl list devices`. Measure each device's data in
  `~/Library/Developer/CoreSimulator/Devices`; the size is in each folder and
  the name is in its `device.plist`. Also list unavailable devices, and
  runtimes with `xcrun simctl runtime list -v`, especially betas and duplicates.
- **Android.** List virtual devices in `~/.android/avd`, running emulators with
  `adb devices`, and the SDK's system images, NDKs and build tools. The SDK is
  at `$ANDROID_HOME`, `~/Library/Android/sdk` on macOS or `~/Android/Sdk` on
  Linux. A system image no remaining virtual device uses can go with it.
- A device named after a project or worktree was made by an agent. Read the
  project's scripts to learn whether they recreate it when it's missing. If
  they do, removing it costs little.

### Git

Check every repository in the owner's development folders, such as
`~/Development`, `~/code`, `~/src` or `~/projects`. Ask the owner if none of
those exist.

- **Worktrees.** List them with `git worktree list`, and find stale records with
  `git worktree prune --dry-run`. Also look for worktree folders inside
  repositories, such as `.worktrees` and hidden harness worktree folders. For
  each one, check for uncommitted changes, unpushed commits, and whether its
  branch is merged.
- **Merged branches.** `git merge-base --is-ancestor BRANCH main` is true for a
  merged branch. For squash merges, `git cherry main BRANCH` marks commits
  already in main with `-`. Also look for branches whose upstream is `[gone]`.
- **Unmerged branches.** Count the commits not in main, and note the last commit
  date and whether the branch is pushed.
- Stashes.
- Untracked files that look like agent output at the top of a repository, such
  as reviews, plans, archives and logs.

### Build output and dependencies

- Inside projects: `node_modules`, `target`, `dist`, `build`, `out`, `.build`,
  `.next`, `.turbo`, `.gradle`, `.cxx`, `.venv`, `__pycache__`, `Pods`,
  `DerivedData`, `coverage`, playwright-report and test-results.
- Look hardest at large build folders, at projects nobody works on any more, and
  at copies left in old worktrees.
- Xcode on macOS: `DerivedData`, and `iOS DeviceSupport`, with one folder per
  device and OS version; an old OS version is safe to remove. Keep `Archives`,
  which are needed to read crash reports.

### Caches

These are usually low value, because they rebuild themselves. Measure them in
groups:

- Package managers: pnpm, npm, yarn, bun, pip, uv, poetry, cargo, Go, Gradle,
  Maven, CocoaPods, SwiftPM and Homebrew.
- Toolchains: rustup, mise and asdf. Old versions no project uses are Probable.
- Test browsers: Playwright and Puppeteer.
- `~/Library/Caches` on macOS, and `~/.cache` on both systems.

### Agent files

- **Transcripts for folders that no longer exist.** Don't work out the folder
  from a transcript folder's name. See "Traps" below.
- **Harness data that keeps growing**, such as archived sessions, log databases,
  conversation histories and agent artifact or brain folders.
- **Scratch and temp folders:** `/tmp`, `$TMPDIR`, harness scratch folders, and
  spare or probe workspaces.
- **Diagnostic leftovers:** process samples, core dumps (`/cores` on macOS,
  `coredumpctl list` on Linux) and crash logs.

### Other places

- Mounted installer and disk images: `hdiutil info` on macOS, `mount` and
  `losetup -l` on Linux.
- The Trash: `~/.Trash` on macOS, `~/.local/share/Trash` on Linux. Its size
  doesn't come back until it is emptied.

## Traps

Each of these has led to a wrong proposal before.

- **A suffix can mean "in use".** A volume or simulator named
  `project-3237258f` looked like it belonged to a deleted worktree. The suffix
  was a hash of the main checkout's path, so it was a live cache. Find out where
  a suffix comes from in the project's scripts before calling it stale.
- **A folder's date lags its contents.** A folder's own date changes only when
  an entry is added or removed. Build folders dated weeks ago held files built
  that day. Check the newest file inside: `find DIR -newermt DATE | head`.
- **Transcript folder names lose information.** Harnesses encode a path into a
  folder name by turning `/` into `-`. You can't tell machine-cleanup from
  machine/cleanup, so real projects look orphaned. Read the working folder
  (`cwd`) recorded inside the transcript instead.
- **A branch can be merged but refuse `-d`.** Git refuses when the branch's
  remote copy is behind, even if main has every commit. Check it's an ancestor
  of main, then `-D` loses nothing.
- **Container and VM space comes back late.** Docker Desktop, OrbStack and other
  VM-backed tools keep a disk image that may not shrink straight away. Free
  space can look unchanged right after you remove images.

## Step 3: Sort what you found

Sort every item into one of four groups:

- **Obvious.** It has no value and nothing uses it. Removing it loses nothing
  that can't be recreated. Examples: branches merged into main, stopped test
  containers, anonymous volumes nothing uses, untagged images, stopped
  throwaway test VMs, stale worktree records.
- **Probable.** It's likely unneeded, but the owner should look. Removing it
  either loses something, such as unmerged commits, data in a named volume or
  session history, or makes a slow rebuild. Say what would be lost.
- **Low value / ignore.** Caches and build output that rebuild themselves, and
  things worth keeping. Don't list these one by one. Give the total size of each
  group so the owner knows.
- **Don't touch.** In use by a running or paused session, a service the owner
  uses, on the standing don't-touch list (including release branches and items
  from the local decisions file), or the owner's own data. List these briefly,
  so the owner can see you found them.

## Step 4: Propose, and wait for approval

- Lead with free disk space and how much each group would free.
- Give Obvious and Probable as tables: the item, its size and why. For Probable,
  add what would be lost.
- Give Low value as a short list of totals, and Don't touch as a short list of
  names.
- End by asking which items to remove. Then wait.

## Step 5: Clean up

- **Check again first.** Just before each removal, confirm nothing has started
  using the item since the survey. A paused session may have resumed.
- **Go in order:** processes, then containers, then VMs, then files.
- **Use each tool's own delete command,** such as `git branch -d`,
  `git worktree remove`, `docker rm`, `docker rmi`, `docker volume prune`,
  `orb delete`, `tart delete`, `xcrun simctl delete`, `xcrun simctl runtime
  delete`, `avdmanager delete avd` and `sdkmanager --uninstall`. Read the
  command's `--help` when a flag changes what it removes. In recent Docker, for
  example, `docker volume prune` removes only anonymous volumes unless you add
  `--all`.
- **Move files to the Trash** instead of deleting them: `trash` on macOS, and
  `gio trash` or trash-put on Linux.
- **Record each unmerged branch's commit ID** before deleting it, so it can be
  restored.
- **Stop when something fails** or an assumption turns out wrong. Leave that
  item, don't work around it, and report it. For example, if a push is refused,
  keep the worktree it came from.

## Step 6: Report

- What you removed, with sizes.
- What you skipped, and why.
- Free space before and after. Say how much is waiting in the Trash, and that
  container and VM space may come back later.
- The commit IDs of deleted unmerged branches.
- The decisions the owner made. Offer to add lasting ones to
  `${XDG_CONFIG_HOME:-$HOME/.config}/emce-toolbox/machine-cleanup.md`, creating
  the file and its parent folder as a Markdown list when it doesn't exist yet.
