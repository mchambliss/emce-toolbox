# Review and Antigravity Spikes: One Source, Two Plugins

Review of `docs/specs/2026-12-10-one-source-two-plugins.md` (draft at commit `77a8a03`), with live verification against Antigravity and Claude Code.

- **Checked on:** 2026-12-10
- **Environment:** `agy` 1.5.28, Antigravity Desktop App 2.39.0, Claude Code 2.1.341, macOS
- **Cross-checked against:** `/Users/me/Development/emce-toolbox-agy` (existing Antigravity plugin)
- **Docs checked live:**
  - `https://antigravity.google/docs/plugins.md`
  - `https://antigravity.google/docs/build-plugins.md`
  - `https://antigravity.google/docs/rules.md`
  - `https://antigravity.google/docs/hooks.md`
  - `https://antigravity.google/docs/subagents.md`
  - `https://antigravity.google/docs/sandbox.md`
  - `https://antigravity.google/docs/permissions.md`
  - `https://antigravity.google/docs/commands/compact.md`
  - `https://antigravity.google/docs/cli/modes.md`
  - `https://code.claude.com/docs/en/plugins-reference.md`
  - `https://code.claude.com/docs/en/plugins/marketplace-reference.md`
  - `https://code.claude.com/docs/en/plugins/loading.md`
  - `https://code.claude.com/docs/en/plugins/host-marketplace.md`
  - `https://code.claude.com/docs/en/plugins/install.md`

---

## Summary

The orphan-branch + `shared/` + named-gaps architecture is sound and directly serves easy multi-harness maintenance, zero drift, and clean remote installs without built copies on `main`.

Live spikes proved most of the spec's Antigravity assumptions, **disproved one major assumption** (hardcoded `~/.gemini/...` paths fail in Antigravity's `read_file`), surfaced a **Wave 2/3 workspace-testing trap** with `bin/` on `PATH`, and identified **five correctness/validation items** in the build/release contract plus **eight simplifications** across Waves 1–3.

A second round of spikes (Spikes 9–13, cross-checked with `/Users/me/Development/emce-toolbox-agy`) resolved five open Wave 2/3 questions:

- **Compaction:** No simpler hook event exists than counting `"type":"CHECKPOINT"` in `transcriptPath` during `PreInvocation`, but the hook shrinks from 425 lines to ~40–50 lines.
- **Claude reviews:** Must run outside Antigravity's sandbox (which blocks network, `~/.claude` auth, and nested `sandbox-exec`, while mounting the repo read-write), keeping Claude Code's own read-only sandbox intact (~250–300 lines vs. 747).
- **Worktrees:** `cd "<worktree>" && <command>` runs with zero permission prompts (no `--workdir` script flags needed), though CLI `--sandbox` blocks `.git` writes until retried with `BypassSandbox: true`.
- **Parallel sessions:** `Workspace: "share"` subagents run in linked git worktrees and can self-merge into `main`; switching off `subagent-*` with `git switch -c "<branch>"` keeps unmerged commits alive across `manage_subagents(kill)`.
- **Desktop App 2.39.0:** Matches CLI plugin loading (`rules/`, `hooks.json`, `skills/`, `agents/`, `bin/` on `PATH`, `transcript.jsonl`), except Desktop `run_command` has no `BypassSandbox` parameter and governs unsandboxed commands through presets and `Settings -> Permissions`.

---

## Live Spike Results

### Summary table

| # | Spec assumption (lines) | Verdict | Key finding |
|---|---|---|---|
| 1 | `agy plugin install .../tree/antigravity` installs an orphan branch; bare URL fails cleanly when `main` has no plugin (L31, L212) | **Confirmed** | Works cleanly, preserves `+x`, passes `--strict`, replaces on re-run even with same version. Keeps `.git/` in installed dir (passes `--strict`). |
| 2 | Hardcoding `~/.gemini/config/plugins/emce-toolbox` for `${CLAUDE_PLUGIN_ROOT}` and `@ROOT@` (L134, L214) | **Broken** | `read_file` rejects `~/` in both Desktop App and `agy -p` (`path is not absolute`); double-quoted `"~/.gemini/..."` fails in bash; breaks workspace test builds. |
| 3 | Native replacement: bare `@../<path>` in plugin rules (bonus spike) | **Confirmed** | Rewrites at load time to exact absolute `@/abs/path/...`, even inside `@[label](path)` includes and even outside the workspace. |
| 4 | Installed plugin `bin/` is on `PATH`, workspace plugin `bin/` is not (L215) | **Confirmed (testing trap)** | True in Desktop, `agy -p`, `--sandbox`, and subagents. Workspace tests silently hit stale global `bin/` unless `PATH` prepends the built `bin/`. |
| 5 | `@[label](path)` rule includes work inside plugin `rules/` (L132, L216) | **Confirmed** | Expands verbatim in both `rules/AGENTS.md` and `rules/habits.md` (`trigger: always_on`) for main sessions and default subagents; passes `--strict`. |
| 6 | `inheritCustomizations: false` hides plugin rules and project `AGENTS.md` (L138–140, L217) | **Confirmed** | Default subagent gets plugin rules + workspace `AGENTS.md`; `inheritCustomizations: false` gets none of them (still inherits global plugin `bin/` on `PATH`). |
| 7 | Claude `marketplace.json` `source: "url"` + orphan `claude-code` branch + `v0.4.0` upgrade (L209, L339) | **Confirmed (private-repo caveat)** | Fresh install and `v0.4.0 -> v0.5.0` upgrade both work cleanly. `source: "url"` uses HTTPS only (never SSH), which matters while the repo is private (HTTP 404). |
| 8 | Repo safety invariants (depth-2 harness folders, no external symlinks, `{{` scan, `v0.4.0` tree) | **Confirmed** | Depth-2 layout prevents `agy` bulk-install clobber; `agy` rejects external symlinks; zero `{{` in current text; `v0.4.0` file diff list is exact. |
| 9 | Compaction: simpler hook signal than reading `transcriptPath`? | **No simpler signal** | `SessionStart`, `PreToolUse`, and `PostToolUse` don't fire on `/compact`; no `PostCompact` hook or compaction field in `PreInvocation`. Scanning `transcriptPath` for `"type":"CHECKPOINT"` in `PreInvocation` is still required, but shrinks from 425 lines to ~40–50 lines. |
| 10 | Claude reviews: inside or outside Antigravity sandbox? | **Outside only** | Clean `agy --sandbox` blocks network, `~/.claude/.credentials.json`, `claude auth status`, and nested `sandbox-exec` (rc 71), and mounts the repo read-write. Must run outside Antigravity's sandbox with Claude's own read-only sandbox (~250–300 lines vs. 747). |
| 11 | Worktrees: does `cd "<worktree>" && <command>` trigger a permission prompt? | **No prompt (`.git` lock caveat)** | Zero prompts across `--mode auto --sandbox`, `proceed-in-sandbox`, and `request-review` with `command(git)` alone (`command(cd)` not required). Under CLI `--sandbox`, `.git` writes fail (`index.lock: Operation not permitted`) until retried with `BypassSandbox: true`. |
| 12 | Parallel sessions: `Workspace: "share"` self-merge and branch survival | **Confirmed (with `git switch -c`)** | Creates a linked worktree sharing `.git`; subagent can self-merge into `main`. `manage_subagents(kill)` deletes both the worktree and auto-generated `subagent-*` branch, while a named branch created with `git switch -c` survives `kill` even when unmerged. |
| 13 | Desktop App (2.39.0) parity with CLI (1.5.28) | **Confirmed (permission UX differs)** | Loads `rules/`, `hooks.json`, `skills/`, `agents/`, `bin/` on `PATH`, and `transcript.jsonl` identically. Desktop `run_command` omits `BypassSandbox` and uses UI presets + `Settings -> Permissions` (stored separately from CLI settings). |

---

### Detailed spike evidence

#### Spike 1: Orphan `antigravity` branch remote install and update

- **Setup:** Created a local bare git repo with `main` holding `.claude-plugin/marketplace.json`, `shared/`, `claude-code/plugin/.claude-plugin/plugin.json`, and `antigravity/plugin/plugin.json` (no plugin at root), plus an `--orphan` `antigravity` branch holding a complete Antigravity plugin (`plugin.json`, `rules/AGENTS.md`, `contracts/standard.md`, `skills/hello/SKILL.md`, `bin/spike-tool` `0755`, `README.md`, `LICENSE`). Mapped `https://github.com/spike-owner/spike-repo(.git)` to the bare repo via `git` `url.insteadOf` in an isolated `HOME`.
- **Observed:**
  - `agy plugin install https://github.com/spike-owner/spike-repo` (bare URL): failed cleanly with `Error: could not detect plugin structure at ...`.
  - `agy plugin install https://github.com/spike-owner/spike-repo/tree/antigravity`: cloned the orphan branch and installed into `~/.gemini/config/plugins/emce-toolbox`, preserving `-rwxr-xr-x` on `bin/spike-tool`.
  - `agy plugin validate --strict` on the installed folder: passed with 0 errors and 0 warnings (only the standard `no logo` note).
  - Re-running `agy plugin install .../tree/antigravity` after pushing a new commit replaced the existing installation cleanly (`replaced existing installation`), **both** with a version bump (`0.6.0 -> 0.6.1`) and with the same version (`0.6.1`).
  - Minor note: `agy plugin install` from a GitHub branch leaves `.git/` inside `~/.gemini/config/plugins/emce-toolbox/.git/`. It does not trigger validation errors or warnings, and the orphan branch keeps its size tiny.

#### Spike 2: Hardcoded `~/.gemini/config/plugins/emce-toolbox` (BROKEN)

- **Setup:** Called `read_file` with literal `Path: "~/.gemini/config/plugins/emce-toolbox/plugin.json"` in both Antigravity Desktop App and `agy -p` (1.5.28), tested `bash -c 'ls "~/.gemini/config/plugins/emce-toolbox/plugin.json"'`, and tested `@~/.gemini/config/plugins/emce-toolbox/steps/review.md` inside a plugin rule.
- **Observed:**
  - Antigravity Desktop App `read_file`:
    ```text
    Encountered error in tool execution: declaring permissions: failed to parse path: ~/.gemini/config/plugins/emce-toolbox/plugin.json must be an absolute path: path is not absolute
    ```
  - `agy -p` (1.5.28) `read_file`: identical error verbatim.
  - Double-quoted bash path: `ls: ~/.gemini/config/plugins/emce-toolbox/plugin.json: No such file or directory` (`~` does not expand inside double quotes).
  - `@~/.gemini/...` inside a rule file: left unexpanded verbatim.
- **Impact:** Hardcoding `~/.gemini/config/plugins/emce-toolbox` in `rules.md` or `skills/*/SKILL.md` causes agents that follow the path literally to fail `read_file` and forces a special test-only build override for workspace test sessions (L166–L167), meaning test sessions do not run on the exact built artifact that ships.

#### Spike 3: Native Antigravity `@../<path>` rewriting in plugin rules (PROVEN REPLACEMENT)

- **Setup:** Created a workspace plugin with `steps/review.md`, `rules.md`, and `rules/AGENTS.md` containing `@[Rules](../rules.md)`. Put three lines in `rules.md`:
  - `Option 1 (rel to rules/AGENTS.md): @../steps/review.md`
  - `Option 2 (rel to rules.md): @steps/review.md`
  - `Option 3 (tilde): @~/.gemini/config/plugins/emce-toolbox/steps/review.md`
  Also tested backticked `` `@../steps/review.md` `` and tested an `@../../../outside.md` reference resolving to a file outside the workspace.
- **Observed in `agy -p`:**
  - `Option 1` was rewritten at load time to the exact canonical absolute path:
    ```text
    Option 1 (rel to rules/AGENTS.md): @/var/folders/.../ws/.agents/plugins/spike-nest/steps/review.md
    ```
  - `Option 2` (`@steps/review.md`), `Option 3` (`@~/.gemini/...`), and backticked `` `@../steps/review.md` `` were **not** rewritten.
  - `@../../../outside.md` (target outside the workspace) was **also** rewritten to `@/var/folders/.../outside.md`.
  - The agent read the referenced `review.md` directly via `read_file` with zero errors, and `agy plugin validate --strict` passed.
- **Takeaway:** `@[label](path)` expands first, and then bare `@../<path>` resolves relative to `rules/AGENTS.md` into the true absolute path on disk — working identically in `~/.gemini/config/plugins/emce-toolbox` (for any `$HOME`), in `.agents/plugins/emce-toolbox`, or in any install folder name.

#### Spike 4: Installed vs. workspace plugin `bin/` on `PATH`

- **Setup:** Checked `PATH` and `command -v` for installed global scripts (`review-prep`, `build-status`, `review-check`, `claude-review`, `codex-review`) and a workspace plugin script (`spike-ws-bin` in `.agents/plugins/spike-plug/bin/`) across Antigravity Desktop App, `agy -p`, `agy -p --sandbox`, and both `spike-sub-inherit` and `spike-sub-noinherit` subagents. Then tested `PATH="$TMP/override-bin:$PATH" agy -p ...` with a shadowed `review-prep`.
- **Observed:**
  - Desktop App, `agy -p`, `agy -p --sandbox`, and both subagents all had `/Users/me/.gemini/config/plugins/emce-toolbox/bin` appended at the **end** of `PATH`.
  - Workspace plugin `bin/` was **not** added to `PATH` (`ws_bin=MISSING`).
  - Prepending `$TMP/override-bin` to `PATH` cleanly overrode the global plugin's `review-prep` (`OVERRIDE_OK`).
- **Wave 2/3 testing trap:** When `tests/scenarios.sh` loads a workspace copy of the Antigravity plugin (`.agents/plugins/emce-toolbox`), Antigravity loads the workspace Markdown, **but bare script invocations still hit the globally installed `~/.gemini/config/plugins/emce-toolbox/bin/`** (stale binaries!) unless the test runner prepends the built plugin's `bin/` to `PATH` and strips any `/.gemini/config/plugins/` entries (mirroring how Claude's `tests/scenarios.sh` strips `/.claude/plugins/`).

#### Spike 5 & Spike 6: Plugin `rules/` `@[label](path)` includes and subagent inheritance

- **Setup:** Created `.agents/plugins/spike-plug/` with `rules/AGENTS.md` (`@[Rules](../rules.md)`), `rules/habits.md` (`trigger: always_on`, `@[Standard](../contracts/standard.md)`), workspace `AGENTS.md`, `agents/spike-sub-inherit.md` (default `inheritCustomizations: true`), and `agents/spike-sub-noinherit.md` (`inheritCustomizations: false`). Ran `agy -p` and invoked both subagents in parallel.
- **Observed:**
  - Main session and `spike-sub-inherit`: all three tokens (`rules.md`, `contracts/standard.md`, workspace `AGENTS.md`) appeared verbatim in `<user_rules>` without calling `read_file`.
  - `spike-sub-noinherit`: **none** of the three tokens appeared in its system instructions (confirming L138–L140 and L217). It still inherited global `~/.gemini/config/plugins/emce-toolbox/bin` on `PATH`.
  - `agy plugin validate --strict` passed cleanly with 0 warnings.

#### Spike 7: Claude Code `source: "url"` + orphan `claude-code` branch + `v0.4.0` upgrade

- **Setup:** Local bare git repo via `url.insteadOf`. First installed `v0.4.0` (`source: "./"` on `main`) into an isolated `CLAUDE_CONFIG_DIR`. Then pushed an orphan `claude-code` branch at `v0.5.0` and updated `main`'s `.claude-plugin/marketplace.json` to `{"source": "url", "url": "https://github.com/spike-owner/spike-repo.git", "ref": "claude-code"}`. Ran `claude plugin marketplace update emce-toolbox && claude plugin update emce-toolbox@emce-toolbox`, and also tested a fresh install into a second empty `CLAUDE_CONFIG_DIR`.
- **Observed:**
  - Upgrade printed `Plugin "emce-toolbox" updated from 0.4.0 to 0.5.0 for scope user` and cached only the `claude-code` branch contents under `plugins/cache/emce-toolbox/emce-toolbox/0.5.0/`.
  - Fresh install succeeded with the exact same result.
- **Private-repo caveat:** `https://github.com/mchambliss/emce-toolbox` currently returns `HTTP 404` (private). Per `https://code.claude.com/docs/en/plugins/host-marketplace.md`, `"source": "url"` with an `https://` URL clones **only over HTTPS** and never falls back to SSH. That works on machines with a stored HTTPS credential helper (matching your `origin` remote) and is ideal once the repository is public (no `CLAUDE_CODE_PLUGIN_PREFER_HTTPS=1` needed), but SSH-only machines will fail while the repo remains private.

#### Spike 8: Layout safety invariants and repo baseline checks

- **Depth-2 folders prevent `agy` bulk-install clobber:** Tested live earlier that if a repo without a root manifest places sibling plugins at depth 1 (`antigravity/` + `claude/`) or both under `plugins/`, `agy plugin install <bare-url>` detects a bulk plugins directory, installs both alphabetically, and **silently overwrites `antigravity` with an auto-converted `claude` plugin**. Keeping both harnesses at depth 2 (`claude-code/plugin/`, `antigravity/plugin/`) avoids this completely.
- **External symlinks are rejected by `agy plugin install`:** Tested live (`Error: failed to copy plugin: symlink ... points outside ...`). The spec's copy-and-fill build avoids this completely.
- **No `{{` collisions in current repo:** `grep -rn '{{'` across `rules.md`, `habits.md`, `contracts/`, `harness/`, `agents/`, `skills/`, `steps/`, `templates/` returned `NONE`.
- **`v0.4.0` file diff list (L354):** `git ls-tree -r --name-only v0.4.0` matches the spec's exact list of files expected to be `v0.4.0`-only (`AGENTS.md`, `CLAUDE.md`, `.gitignore`, `docs`, `tests`, `shared-files.txt`, `.claude-plugin/marketplace.json`).

#### Spike 9: Compaction detection (Wave 2/3)

- **Setup:** Installed a workspace plugin registering all 6 Antigravity hook events (`SessionStart`, `PreInvocation`, `PostInvocation`, `PreToolUse`, `PostToolUse`, `Stop`) logging full stdin JSON and `"type":"CHECKPOINT"` counts in `transcriptPath`. Ran a multi-turn `agy` session across both bare `/compact` and `/compact <message>`. Cross-checked against `emce-toolbox-agy/hooks/compacted.sh` (425 lines) and `https://antigravity.google/docs/hooks.md`.
- **Observed:**
  - Antigravity exposes no `PreCompact` or `PostCompact` hook event.
  - Neither `SessionStart`, `PreToolUse`, nor `PostToolUse` fired on `/compact`.
  - `PreInvocation` stdin contains no compaction flag or checkpoint count, and `initialNumSteps` climbs monotonically (`1 -> 4 -> 7 -> 11`) rather than resetting.
  - **Exact timing nuance:**
    - On bare `/compact`: `PreInvocation` runs at `inv=0` before compaction (`cp=0`); compaction writes `"type":"CHECKPOINT"` and ends the turn, so the next turn's `PreInvocation` (`inv=0`) sees `cp=1` **before** the model runs.
    - On `/compact <message>`: `PreInvocation` runs at `inv=0` *before* compaction writes `"type":"CHECKPOINT"` (still old `cp`); compaction then writes `CHECKPOINT` and invokes the model immediately without re-running `PreInvocation`, so `PreInvocation` sees the new `CHECKPOINT` on `inv=1` (after the first tool call) or on the following turn.
- **Takeaway & `emce-toolbox-agy` hints:**
  - Reading `transcriptPath` for `"type":"CHECKPOINT"` in `PreInvocation` and comparing against a counter under `$artifactDirectoryPath/scratch/` is still the only hook signal.
  - Core detection only needs ~35–40 lines (count checkpoints, compare counter, emit recovery + `build-status --here`).
  - **Wave 3 subagent trap:** Parallel streams run as `Workspace: "share"` subagents, so they have `conversationId != rootConversationId`. Skipping all non-root conversations would break stream compaction recovery; checking whether `cwd` is in a linked worktree (`git_dir != git_common_dir`) or running `build-status --here` adds ~10 lines. (`emce-toolbox-agy` also added `--local-only` to `build-status` so coordinator compaction does not dump every parallel stream's ledger.)
  - The ~170-line `post_reads` transcript parser in `emce-toolbox-agy/hooks/compacted.sh` exists only to suppress a duplicate reminder during the `/compact <message>` `inv=1` window and can be omitted unless duplicate reminders prove annoying in practice.

#### Spike 10: Claude reviews inside vs. outside Antigravity's sandbox (Wave 2)

- **Setup:** Tested `curl https://api.anthropic.com`, `ls ~/.claude/.credentials.json`, `claude auth status`, and `sandbox-exec -p "(version 1)(allow default)" /usr/bin/true` inside clean `agy -p --mode auto --sandbox` (isolated `--settings` with zero user allow rules on macOS Seatbelt). Also ran a sandboxed `claude -p` directly outside Antigravity's sandbox on Claude Code 2.1.341 and compared `emce-toolbox-agy/bin/claude-review` (747 lines) against `emce-toolbox/bin/agy-review` (286 lines).
- **Observed inside clean `agy --sandbox`:**
  1. **Network blocked:** `curl https://api.anthropic.com` failed with `curl: (6) Could not resolve host: api.anthropic.com`.
  2. **Auth blocked:** `ls ~/.claude/.credentials.json` failed with `Operation not permitted`; `claude auth status` returned `loggedIn: false` (rc 1), whereas outside the sandbox it returned `loggedIn: true`, `authMethod: "claude.ai"`. Even with custom user allow rules exposing `~/.claude` and a sandbox proxy, `claude -p` failed OAuth renewal (`Failed to authenticate: this login reached its time limit and cannot be renewed`).
  3. **Nested OS sandbox rejected:** `sandbox-exec -p "(version 1)(allow default)" /usr/bin/true` failed with exit `71`:
     ```text
     sandbox-exec: sandbox_apply: Operation not permitted
     ```
  4. **Workspace is read-write:** `agy --sandbox` mounts the workspace read-write, so running unsandboxed `claude` inside `agy --sandbox` would not isolate the repo from Bash writes.
- **Observed outside `agy --sandbox` on Claude Code 2.1.341:**
  - Running sandboxed `claude -p` still creates `<repo>/.claude/.cc-writes`. (`emce-toolbox-agy/bin/claude-review` reference-counts cleanup on the git common dir so concurrent parallel-stream Claude reviews do not unlink it under each other.)
- **Takeaway:**
  - Antigravity **must** run `claude-review` outside Antigravity's sandbox (`BypassSandbox: true` in CLI; preset or `command(claude-review)` allow rule in Desktop App), and `claude-review` **must** keep Claude Code's own read-only OS sandbox.
  - `claude-review` can shrink from 747 lines to **~250–300 lines** (matching `agy-review`'s 286 lines): keep `unset ANTHROPIC_API_KEY`, `sandbox-exec` / `bwrap`+`socat` preflight, `claude auth status`, read-only `--settings` JSON (`failIfUnavailable: true`, `allowUnsandboxedCommands: false`, `denyWrite`, `denyRead: ["~"]`, `allowRead`, `network.allowedDomains: []`, `GIT_CONFIG_GLOBAL=/dev/null`), and `.claude/.cc-writes` cleanup; drop the ~130-line retry/error-regex loop (`agy-review` has none), verbose boilerplate, and simplify `.cc-writes` locking unless concurrent Wave 3 reviews share one root.

#### Spike 11: Worktrees with `cd "<worktree>" && <command>` (Wave 2/3)

- **Setup:** Created both an inside-workspace worktree (`<repo>/.worktrees/wt-in`) and an outside-workspace worktree (`/tmp/.../wt-out`). Tested `cd "<worktree>" && git status --short` and `cd "<worktree>" && git add ... && git commit -m ...` in `agy` 1.5.28 **without** `--dangerously-skip-permissions` across three permission configurations: (1) `--mode auto --sandbox`, (2) `toolPermission: "proceed-in-sandbox"` (Request Review + sandbox, zero allow rules), and (3) `toolPermission: "request-review"` (no sandbox) with only `command(git)` in `permissions.allow`.
- **Observed:**
  - `cd "<worktree>" && git status --short` ran with **zero permission prompts** in all three modes, for both inside-workspace and outside-workspace worktrees. `command(cd)` was **not** required even in `request-review` mode — only `command(git)`.
  - **CLI sandbox `.git` write surprise:** Inside `agy --mode auto --sandbox`, `git add` / `git commit` failed with exit `128` in both the main checkout and linked worktrees:
    ```text
    fatal: Unable to create '.../.git/index.lock': Operation not permitted
    fatal: Unable to create '.../.git/worktrees/wt-in/index.lock': Operation not permitted
    ```
    Retrying with `BypassSandbox: true` succeeded immediately under `--mode auto` with no prompt and landed both commits.
- **Additional `emce-toolbox-agy` shell hints:**
  - Antigravity's `run_command` does **not** set `GIT_EDITOR=true` automatically (unlike Claude Code's Bash tool), so `git revert --continue` and `git rebase --continue` hang unless prefixed with `GIT_EDITOR=true` (or `git -c core.editor=true`).
  - `skills/build/SKILL.md` L40 uses `$(git rev-parse --git-path info/exclude)`. Per `https://antigravity.google/docs/permissions.md`, command substitution `$(...)` disables prefix matching under Request Review and forces an exact-command approval (fine in `auto` mode; avoidable in a main checkout by appending directly to `.git/info/exclude`).
- **Takeaway:** `cd "<worktree>" && <command>` works cleanly without prompts, so `shared/` does not need `--workdir` flags on `build-status` or `review-prep` (and Antigravity harness rules only need short notes for `BypassSandbox: true` on `.git` writes and `GIT_EDITOR=true` on rebase/revert `--continue`).

#### Spike 12: Parallel sessions with `Workspace: "share"` subagents (Wave 3)

- **Setup:** Ran `agy -p --mode auto --sandbox` in a temp git repo and invoked `invoke_subagent(TypeName: "self", Workspace: "share", Model: "flash")` across three tests:
  1. Subagent commits a file and self-merges into `main` via `git -C "<main-checkout>" merge --ff-only <branch>`, then parent calls `manage_subagents(kill_all)`.
  2. Subagent commits on its default `subagent-*` branch without merging, and parent exits without calling `kill`.
  3. Subagent switches off `subagent-*` via `git switch -c stream-x` (pattern from `emce-toolbox-agy/templates/coordination.md`), commits without merging, and parent calls `manage_subagents(kill_all)`.
- **Observed:**
  - `Workspace: "share"` created a real linked git worktree at `~/.gemini/antigravity-cli/worktrees/<parent-conv-id>/subagent-<Role>-self-<hash>` on branch `subagent-<Role>-self-<hash>`, sharing `--git-common-dir` (`<repo>/.git`) with the parent checkout.
  - **Self-merge succeeded:** The subagent committed `share-work.txt` (retrying with `BypassSandbox: true` for `.git`) and fast-forwarded `main` itself via `git -C "<main-checkout>" merge --ff-only` with no permission error.
  - **Survival without `kill`:** Leaving an idle unmerged `Workspace: "share"` subagent un-killed preserved both its worktree and branch on disk after the parent exited.
  - **Survival across `kill` / `kill_all`:**
    - When left on the auto-generated `subagent-*` branch, `kill_all` deleted **both** the worktree directory **and** the `subagent-*` branch ref (merged commits stayed on `main`; unmerged commits became dangling objects in `.git`).
    - When the subagent switched off `subagent-*` onto `stream-x` via `git switch -c stream-x`, `kill_all` deleted the worktree and auto-generated `subagent-*` branch, **while `stream-x` and its unmerged commit (`f56e7be`) survived intact in `git branch`**.
- **Takeaway:** Parallel streams in Antigravity *can* run as `Workspace: "share"` subagents and self-merge into `main` just like Claude's, as long as each stream runs `git switch -c "<branch>"` at start so unfinished or unmerged work survives `manage_subagents(kill)`. (`emce-toolbox-agy` had the coordinator merge into `main` to avoid concurrent merge races and Desktop cross-workspace sandbox issues; self-merging with a git lock or coordinator-sequenced merge lets Wave 3 share much more of `templates/coordination.md`.)

#### Spike 13: Desktop App (2.39.0) vs. CLI (1.5.28) parity

- **Setup:** Inspected live session context, `run_command` tool declaration, `PATH`, hooks, skills, subagents, and transcript layout inside Antigravity Desktop App 2.39.0, cross-checked against CLI 1.5.28 and `https://antigravity.google/docs/sandbox.md` + `permissions.md`.
- **Observed:**
  - **Identical plugin loading:**
    - `rules/AGENTS.md` and `rules/habits.md` load into `<user_rules>` alongside workspace `AGENTS.md` and `.agents/rules/*.md`.
    - `hooks.json` fires (`SessionStart` injected `emce-toolbox plugin root: ...`, and `PreInvocation` fired live after compaction).
    - `skills/` (`brainstorm`, `build`, `diagnose`, `foundations`) and `agents/` (`builder`, `reviewer`) load under bare names.
    - Installed plugin `bin/` is appended to `run_command`'s `PATH` (`build-status`, `review-prep`, `review-check`, `claude-review`, `codex-review` all resolved by bare name).
    - Transcripts use the same `transcript.jsonl` / `transcript_full.jsonl` JSONL schema under `~/.gemini/antigravity/brain/<id>/.system_generated/logs/` (hooks receive dynamic paths via `transcriptPath` and `artifactDirectoryPath`).
  - **Operational differences from CLI:**
    - **No `BypassSandbox` parameter in Desktop App `run_command`:** CLI 1.5.28 exposes `BypassSandbox: boolean`; Desktop App 2.39.0's `run_command` exposes only `CommandLine`, `IsDaemon`, `NotificationTimeoutSeconds`, `WaitMsBeforeAsync`, and `toolSummary` (neither exposes `Cwd`). In Desktop App 2.39.0+, unsandboxed execution is controlled by the permission preset (`Request Review` / `Auto` / `Turbo`) and **Settings -> Permissions** `command(...)` allow rules (which cover both inside and outside the sandbox).
    - **Separate permission storage:** Desktop App (**Settings -> Permissions**) and CLI (`~/.gemini/antigravity-cli/settings.json`) store presets and allow/deny rules independently.
  - **Wave 3 ergonomics from `emce-toolbox-agy/steps/parallel.md`:** `agy usage --json` (weekly bucket `remaining_fraction > 0.20`) maps to Claude's `get_usage`; `schedule(DurationSeconds: 1800, TimerCondition: "any", ...)` maps to Claude's app wakeup; Desktop App's composer stays in Queue mode while parallel subagents run unless sent with Option+Enter / Send Immediately.
  - **One hand check left for Wave 2:** `@[label](path)` and bare `@../<path>` rule expansion was verified live in CLI 1.5.28 (docs state rule expansion is shared across App and CLI); verify once in a fresh Desktop App chat after Wave 2 builds.

---

## Correctness Issues to Fix in the Spec

### 1. `tools/release` hardcodes `.claude-plugin/plugin.json` (L320)

- **Problem:** Line 320 says: *"The version is `version` in the built plugin's `.claude-plugin/plugin.json`."* Antigravity's built plugin has `plugin.json` at its root, not `.claude-plugin/plugin.json`. Wave 2/3 `tools/release antigravity` would fail with `fail antigravity has no version`.
- **Fix:** Check `.claude-plugin/plugin.json` first, then `plugin.json` (both in the newly built plugin and in the parent branch commit when checking whether `<version>` is already released). Add a test in `tests/test-release.sh` with a stand-in harness using root `plugin.json`.

### 2. `tools/release` building `HEAD` vs. `tools/build` locating the repo by its own path (L248, L319)

- **Problem:** Line 248 specifies `tools/build` finds the repository by its own script path, while line 319 requires `tools/release` to build what `HEAD` holds regardless of uncommitted work. If `tools/release` invokes the working tree's `$REPO_ROOT/tools/build`, it will build the dirty working tree instead of `HEAD`.
- **Fix:** Specify that `tools/release` exports `HEAD` into a temp directory (for example via `git archive HEAD`) and runs that exported tree's `tools/build <harness> <out>` (or allow `tools/build` to take an explicit source tree, still defaulting to its own location). Fail cleanly if `HEAD` has no `tools/build` or `<harness>/plugin`.

### 3. `tools/release` stale local branch vs. `origin/<harness>` (L323–L324)

- **Problem:** Lines 323–324 say the commit's parent is the local branch tip, falling back to `origin/<harness>` only when no local branch exists. If a local branch exists from an earlier session and `origin/<harness>` moved ahead (for example, released from another machine or worktree), `tools/release` will build on the stale local tip, and `git push --atomic origin main <harness>` will fail non-fast-forward.
- **Fix:** When both `refs/heads/<harness>` and `refs/remotes/origin/<harness>` exist, verify `git merge-base --is-ancestor origin/<harness> <harness>`. If local is behind or diverged, fail loudly (`fail <harness> is behind origin/<harness>`) and leave the branch untouched.

### 4. Scope `tools/build` text transforms to `shared/` Markdown files only (L95, L134, L305–L315)

- **Problem:** Line 95 says gaps live in Markdown files in `shared/`, and line 134 says Antigravity's build maps `${CLAUDE_PLUGIN_ROOT}`, `@ROOT@`, and drops `emce-toolbox:`. Under `tools/build`'s Exact values (L294–L315), it is not stated explicitly that non-Markdown files (`shared/bin/*`) and root `README.md` are excluded from gap scanning and harness rewrites. Dropping `emce-toolbox:` across `README.md` would corrupt Claude Code documentation/examples in Antigravity's copy.
- **Fix:** Explicitly limit gap scanning/filling and Wave 2 Antigravity rewrites to `.md` files originating from `shared/` (never `bin/` scripts and never root `README.md`).

### 5. Wave 2 `agy plugin validate --strict` hook requirement

- **Note from `agy` 1.5.28 changelog:** `agy plugin validate --strict` warns if any hook command in `hooks.json` uses `${PLUGIN_ROOT}` or `$PLUGIN_ROOT`, recommending relative paths (`./hooks/...`) because hook commands already run with CWD set to the plugin root. Keep `antigravity/plugin/hooks.json` on relative `./hooks/...` paths.

---

## Simplifications and Maintenance Improvements

### 1. Replace hardcoded `~/.gemini/...` with Antigravity's native path resolution (highest impact)

Instead of substituting `~/.gemini/config/plugins/emce-toolbox` (which breaks `read_file` and bash quoting and forces a test-only build flag):

- **In `rules.md` (included by `rules/AGENTS.md` via `@[Rules](../rules.md)`):** map `` `@ROOT@/<path>` `` to bare `@../<path>` (without backticks). Antigravity rewrites it at load time to `@/abs/path/to/plugin/<path>` in both global installs and workspace test sessions.
- **In `skills/<name>/SKILL.md`:** map `${CLAUDE_PLUGIN_ROOT}/<path>` to `` `../../<path>` `` (from this file's folder), matching how `steps/*.md` already writes `` `../contracts/findings.md` ``. Antigravity injects every skill's exact absolute path into `<skills>`, so the agent already knows the skill's folder on disk.

**What this eliminates:**
- The `read_file` tilde failure (`path is not absolute`).
- Any `SessionStart` plugin-root injection hook in Antigravity.
- The test-only build-path override (L166–L167): test sessions run on the exact same built Antigravity plugin that ships.

### 2. Invoke `bin/` scripts by bare name in Antigravity too

Because Antigravity puts an installed plugin's `bin/` directory on `PATH` across Desktop, CLI, `--sandbox`, and subagents (Spike 4):

- Antigravity can invoke `build-status`, `review-prep`, `review-check`, and `claude-review` by bare name — matching Claude Code.
- This removes `<plugin-root>/bin/` path-prefix gaps from `shared/` procedures and shortens Antigravity `permissions.allow` rules to `command(review-prep)`, `command(build-status)`, `command(review-check)`, `command(claude-review)`.
- Because Spike 11 proved `cd "<worktree>" && <command>` runs without permission prompts, `shared/bin/build-status` and `shared/bin/review-prep` do **not** need `--workdir` flags (only an optional `--local-only` flag on `build-status` if Wave 3 coordinator compaction uses it).
- For Wave 2/3 live workspace tests (`tests/scenarios.sh`), prepend the built Antigravity plugin's `bin/` to `PATH` and strip `/.gemini/config/plugins/` entries so tests execute the built scripts rather than an installed global copy.

### 3. Single `VERSION` file and multi-harness `tools/release` (optional)

- If both plugins will always ship at the same version, keeping a single root `VERSION` file that `tools/build` stamps into each harness's manifest prevents mismatched versions across `.claude-plugin/plugin.json` and `plugin.json`. (Keep separate `version` fields only if you intentionally want harness-only patch releases without triggering updates on the other harness.)
- Allowing `tools/release` with no arguments (or `--all`) to release every harness present under `HEAD` from the same commit and print the single `git push --atomic origin main claude-code antigravity` command reduces release friction once Wave 2/3 lands.

### 4. Built plugin `README.md` (L106)

Antigravity renders `<plugin-root>/README.md` directly in the App's plugin detail view. Copying the repo's root `README.md` verbatim into both built plugins works cleanly if root `README.md` stays concise and dual-harness; if you want each installed plugin's detail view to show only its own harness's instructions (without Claude auto-mode JSON in Antigravity or vice versa), allow `<harness>/plugin/README.md` to override root `README.md` (or assemble `README.md` via gaps).

### 5. Shrink Antigravity's compaction hook to ~40–50 lines (Wave 2/3)

Keep `PreInvocation` counting `"type":"CHECKPOINT"` in `transcriptPath` against a counter in `$artifactDirectoryPath/scratch/`, plus the linked-worktree (`git_dir != git_common_dir`) check so Wave 3 parallel stream subagents recover too. Drop the ~170-line `post_reads` parser from `emce-toolbox-agy/hooks/compacted.sh` unless duplicate reminders on `/compact <message>` become noticeable in practice.

### 6. Shrink `claude-review` to ~250–300 lines (Wave 2)

Keep the mandatory outside-sandbox security/auth core (`unset ANTHROPIC_API_KEY`, `sandbox-exec`/`bwrap`+`socat` preflight, `claude auth status`, read-only `--settings` JSON, and `.claude/.cc-writes` cleanup — ref-counted only if parallel streams run concurrent Claude reviews). Drop the ~130-line retry/error-classifier loop and verbose boilerplate from `emce-toolbox-agy/bin/claude-review` (747 lines) so it matches `agy-review` (286 lines).

### 7. Drop the `bin/codex-review` wrapper (Wave 3)

`emce-toolbox-agy` wrapped `codex` in a 231-line `bin/codex-review` mainly to eliminate `<`/`>`/`2>` redirections and add `--workdir`. Antigravity's `permissions.md` permits simple file redirects under prefix matching, and Spike 11 proved `cd "<worktree>" && ...` triggers zero prompts. Wave 3 can likely drop `bin/codex-review` and share `shared/steps/codex.md`'s direct `codex exec` commands (running outside Antigravity's sandbox).

### 8. Share parallel self-merge in `templates/coordination.md` (Wave 3)

Because `Workspace: "share"` creates a linked worktree that can self-merge into `main` and preserves unmerged work across `manage_subagents(kill)` once switched off `subagent-*` via `git switch -c "<branch>"` (Spike 12), Wave 3 can share most of `templates/coordination.md` instead of maintaining a coordinator-merges-everything fork. Keep only Antigravity-specific harness notes in gaps (`git switch -c`, `BypassSandbox: true` when exposed, `GIT_EDITOR=true` for rebase/revert `--continue`, `agy usage --json`, `schedule(..., TimerCondition: "any")`, and Desktop Queue-mode steering).
