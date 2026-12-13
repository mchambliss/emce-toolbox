# Tests for `tools/release`. Sourced by tests/emce-toolbox.test.sh.

RL_USAGE='fail usage: tools/release <harness>'

# rl_setup: RL_SRC, a repository of a stand-in source. Its harness `one` is at
# 0.1.0, with an empty build.toml, and both its ignore files name `bin/`, where
# one of its scripts is.
rl_setup() {
  RL_SRC=$(new_repo) || return 1
  mkdir -p "$RL_SRC/tools" "$RL_SRC/shared/bin" "$RL_SRC/one/plugin" "$RL_SRC/docs" || return 1
  cp "$REPO_ROOT/tools/build" "$REPO_ROOT/tools/release" "$RL_SRC/tools/" || return 1
  : > "$RL_SRC/one/build.toml"
  printf 'Terms.\n' > "$RL_SRC/LICENSE"
  printf 'The rules.\n' > "$RL_SRC/shared/rules.md"
  printf 'Not shipped.\n' > "$RL_SRC/docs/spec.md"
  printf '#!/bin/sh\n' > "$RL_SRC/shared/bin/run"
  chmod +x "$RL_SRC/shared/bin/run" || return 1
  printf "bin/\n" | tee "$RL_SRC/.gitignore" > "$RL_SRC/.git/info/exclude"
  rl_git add -f shared/bin || return 1
  rl_manifest one/plugin/.claude-plugin/plugin.json '{"version": "0.1.0"}'
}

# rl_git <args>: runs git in the source.
rl_git() {
  git -C "$RL_SRC" "$@"
}

rl_commit() {
  rl_git add -A && rl_git commit -q -m "A change"
}

# rl_manifest <path> <json>: writes that manifest, and commits the source.
rl_manifest() {
  mkdir -p "$(dirname "$RL_SRC/$1")" && printf '%s\n' "$2" > "$RL_SRC/$1" && rl_commit
}

# rl_run <args>: runs the source's tools/release in TEST_TMP; sets RL_OUT, RL_RC.
rl_run() {
  RL_OUT=$(cd "$TEST_TMP" && "$RL_SRC/tools/release" "$@" 2>&1)
  RL_RC=$?
}

# rl_releases <harness> [branch]: the release works, on <branch>, or else the
# branch named after <harness>, and says the branch's commit.
rl_releases() {
  local branch=${2:-$1}
  rl_run "$1"
  assert_eq "branch=$branch commit=$(rl_git rev-parse "refs/heads/$branch")" "$RL_OUT" "release $1"
  assert_exit 0 "$RL_RC"
}

# rl_refuses <lines> <args>: the release fails with those lines, and no branch
# changes.
rl_refuses() {
  local lines=$1 before
  shift
  before=$(rl_git for-each-ref)
  rl_run "$@"
  assert_eq "$lines" "$RL_OUT" "release $*"
  assert_exit 1 "$RL_RC"
  assert_eq "$before" "$(rl_git for-each-ref)" "the branches after release $*"
}

# rl_state: the source's current branch, index and working tree.
rl_state() {
  rl_git symbolic-ref HEAD
  rl_git rev-parse HEAD
  rl_git status --porcelain --ignored
  rl_git ls-files --stage
  (cd "$RL_SRC" && find . -path ./.git -prune -o -type f -exec cksum {} + | LC_ALL=C sort)
}

test_release_commits_the_built_plugin() {
  rl_setup || return 1
  rl_releases one
  assert_eq '.claude-plugin/plugin.json
LICENSE
README.md
bin/run
rules.md' "$(rl_git ls-tree -r --name-only one)" "the branch's files"
  assert_eq 'The rules.' "$(rl_git show one:rules.md)" "rules.md"
  assert_eq 100755 "$(rl_git ls-tree one bin/run | cut -d' ' -f1)" "the script's mode"
  assert_eq 100644 "$(rl_git ls-tree one rules.md | cut -d' ' -f1)" "the mode of rules.md"
  assert_eq '' "$(rl_git log -1 --format=%P one --)" "the parent"
  assert_eq "0.1.0, built from $(rl_git rev-parse HEAD)" "$(rl_git log -1 --format=%B one --)" "the message"
}

test_release_follows_the_last_one() {
  local first
  rl_setup || return 1
  rl_releases one
  first=$(rl_git rev-parse refs/heads/one)
  rl_refuses 'fail one 0.1.0 is already released: raise its version' one
  rl_git rm -q shared/rules.md || return 1
  printf 'New.\n' > "$RL_SRC/shared/habits.md"
  rl_manifest one/plugin/.claude-plugin/plugin.json '{"version": "0.2.0"}'
  rl_releases one
  assert_eq "$first" "$(rl_git log -1 --format=%P one --)" "the parent"
  assert_eq "0.2.0, built from $(rl_git rev-parse HEAD)" "$(rl_git log -1 --format=%B one --)" "the message"
  assert_eq '.claude-plugin/plugin.json
LICENSE
README.md
bin/run
habits.md' "$(rl_git ls-tree -r --name-only one)" "the branch's files"
}

test_release_follows_origin_without_a_local_branch() {
  local first second
  rl_setup || return 1
  rl_releases one
  first=$(rl_git rev-parse refs/heads/one)
  rl_git update-ref refs/remotes/origin/one "$first" && rl_git branch -q -D one || return 1
  rl_refuses 'fail one 0.1.0 is already released: raise its version' one
  rl_manifest one/plugin/.claude-plugin/plugin.json '{"version": "0.2.0"}'
  rl_releases one
  second=$(rl_git rev-parse refs/heads/one)
  assert_eq "$first" "$(rl_git log -1 --format=%P one --)" "the parent, from origin"
  rl_manifest one/plugin/.claude-plugin/plugin.json '{"version": "0.3.0"}'
  rl_releases one
  assert_eq "$second" "$(rl_git log -1 --format=%P one --)" "the parent, from the local branch"
}

# Codex installs by cloning the default branch and checking out the release
# branch there, which fails when a folder there has the branch's name.
test_release_to_the_branch_the_harness_names() {
  local first
  rl_setup || return 1
  printf "branch = 'one-plugin'\n" > "$RL_SRC/one/build.toml"
  rl_commit || return 1
  rl_releases one one-plugin
  first=$(rl_git rev-parse refs/heads/one-plugin)
  assert_eq '' "$(rl_git for-each-ref refs/heads/one)" "a branch named after the harness"
  assert_eq '.claude-plugin/plugin.json
LICENSE
README.md
bin/run
rules.md' "$(rl_git ls-tree -r --name-only one-plugin)" "the branch's files"
  rl_refuses 'fail one 0.1.0 is already released: raise its version' one
  rl_manifest one/plugin/.claude-plugin/plugin.json '{"version": "0.2.0"}'
  rl_releases one one-plugin
  assert_eq "$first" "$(rl_git log -1 --format=%P one-plugin --)" "the parent"
}

# git expands @{-1} to the branch checked out before, which a release must not move.
test_release_refuses_a_build_toml_that_names_no_branch() {
  local name
  rl_setup || return 1
  rl_git switch -q -c feature || return 1
  for name in "''" "'two words'" "'a..b'" "'-x'" '"a\nb"' '"a\u0000b"' "'@{-1}'"; do
    printf 'branch = %s\n' "$name" > "$RL_SRC/one/build.toml"
    rl_commit || return 1
    rl_refuses 'fail one/build.toml names no branch' one
  done
}

test_release_ignores_uncommitted_work() {
  local before committed
  rl_setup || return 1
  committed=$(rl_git rev-parse HEAD)
  printf '#!/bin/sh\necho mine\n' > "$RL_SRC/tools/build"
  printf 'Changed.\n' > "$RL_SRC/shared/rules.md"
  printf 'Staged.\n' > "$RL_SRC/shared/staged.md"
  printf '{"version": "9.9.9"}\n' > "$RL_SRC/one/plugin/.claude-plugin/plugin.json"
  rl_git add shared/staged.md one || return 1
  printf 'Untracked.\n' > "$RL_SRC/shared/untracked.md"
  printf 'Untracked.\n' > "$RL_SRC/one/plugin/untracked.md"
  printf "branch = 'uncommitted'\n" > "$RL_SRC/one/build.toml"
  printf 'Ignored.\n' > "$RL_SRC/shared/bin/ignored"
  printf 'Changed.\n' > "$RL_SRC/README.md"
  before=$(rl_state)
  rl_releases one
  assert_eq "$before" "$(rl_state)" "the branch, index and working tree"
  assert_eq '.claude-plugin/plugin.json
LICENSE
README.md
bin/run
rules.md' "$(rl_git ls-tree -r --name-only one)" "the branch's files"
  assert_eq 'The rules.' "$(rl_git show one:rules.md)" "rules.md"
  assert_eq '# Test repository' "$(rl_git show one:README.md)" "README.md"
  assert_eq "0.1.0, built from $committed" "$(rl_git log -1 --format=%B one --)" "the message"
}

test_release_finds_a_manifest_at_the_top() {
  rl_setup || return 1
  mkdir "$RL_SRC/two" && : > "$RL_SRC/two/build.toml" || return 1
  rl_manifest two/plugin/plugin.json '{"version": "1.0.0"}'
  rl_releases two
  assert_eq "1.0.0, built from $(rl_git rev-parse HEAD)" "$(rl_git log -1 --format=%B two --)" "the message"
  rl_refuses 'fail two 1.0.0 is already released: raise its version' two
  rl_manifest two/plugin/.claude-plugin/plugin.json '{"version": "2.0.0"}'
  rl_releases two
  assert_eq "2.0.0, built from $(rl_git rev-parse HEAD)" "$(rl_git log -1 --format=%B two --)" \
    "the message, with both manifests"
}

# Codex's plugin, from a copy of this repository's sources, has its manifest at
# the top, and goes on a branch that no folder of the sources is named like.
# gaps.toml names every harness, so the copy holds them all.
test_release_finds_codexs_manifest() {
  local version
  RL_SRC=$(new_repo) || return 1
  cp -R "$REPO_ROOT/tools" "$REPO_ROOT/shared" "$REPO_ROOT/common" "$REPO_ROOT/claude-code" "$REPO_ROOT/antigravity" \
    "$REPO_ROOT/codex" "$REPO_ROOT/gaps.toml" "$REPO_ROOT/LICENSE" "$RL_SRC/" &&
    cp "$REPO_ROOT/README.md" "$RL_SRC/" && rl_commit || return 1
  version=$(jq -r .version "$REPO_ROOT/codex/plugin/plugin.json")
  assert_no_file "$REPO_ROOT/codex-plugin"
  rl_releases codex codex-plugin
  assert_eq "$version, built from $(rl_git rev-parse HEAD)" "$(rl_git log -1 --format=%B codex-plugin --)" \
    "the message"
  assert_eq "plugin.json
skills" "$(rl_git ls-tree --name-only codex-plugin plugin.json skills .claude-plugin)" \
    "the manifest and the skills"
}

test_release_usage() {
  rl_setup || return 1
  rl_manifest plugin/plugin.json '{"version": "1.0.0"}'
  rl_refuses "$RL_USAGE"
  rl_refuses "$RL_USAGE" ''
  rl_refuses "$RL_USAGE" one two
  rl_refuses "$RL_USAGE" three
  rl_refuses "$RL_USAGE" shared
  rl_refuses "$RL_USAGE" .
  rl_refuses "$RL_USAGE" ./one
  mkdir -p "$RL_SRC/three/plugin" || return 1
  printf '{"version": "1.0.0"}\n' > "$RL_SRC/three/plugin/plugin.json"
  rl_refuses "$RL_USAGE" three
}

test_release_refuses_a_plugin_without_a_version() {
  local json
  rl_setup || return 1
  for json in '{}' '{"version": ""}' '{"version": null}'; do
    rl_manifest one/plugin/.claude-plugin/plugin.json "$json"
    rl_refuses 'fail one has no version' one
  done
  rl_git mv one/plugin/.claude-plugin/plugin.json one/plugin/other.json && rl_commit || return 1
  rl_refuses 'fail one has no version' one
}

# The build reads build.toml before the release reads its branch.
test_release_refuses_a_failed_build() {
  rl_setup || return 1
  rl_releases one
  printf 'Use {{tool}}.\n' > "$RL_SRC/shared/rules.md"
  printf "branch = 'a..b'\n" > "$RL_SRC/one/build.toml"
  printf "[path]\none = 'Unused.'\n" > "$RL_SRC/gaps.toml"
  rl_manifest one/plugin/.claude-plugin/plugin.json '{"version": "0.2.0"}'
  rl_refuses "fail one doesn't fill {{tool}}, in shared/rules.md
fail gaps.toml fills {{path}} for one, whose text has no such gap" one
}
