# Codex's part of tests/scenarios.sh: how it starts sessions, and how to judge what
# they did. Sourced after tests/judge.sh, by that script and by
# tests/test-scenarios.sh, which tests it with a fake codex.
#
# - Sessions run on the owner's account and settings, in the sandbox, with no
#   approvals and no rules: no command leaves the sandbox. So `dive-in` can't
#   commit its spec.
# - harness_ready installs the built plugin from a local marketplace in $ROOT, turns
#   off the owner's own emce-toolbox meanwhile, checks that Codex lists its skills
#   as `emce-toolbox:<skill>`, and trusts the built plugin's hooks and no others. $ROOT/codex-added lists each of these before it's made, and
#   harness_done takes back each one, and nothing else: by name, or Codex's
#   baseline of a trusted hook file by its content. It also takes back the folders
#   Codex made for the plugin's data, with the link that its hooks keep there.
# - A session names the plugin by that link, or by the installed folder. A read
#   through the link counts as a read of the file it names.
# - A request's session ends at the first skill or steps file it reads, as in
#   Antigravity's. A read is a command whose output shows the file.
# - agents: the builder and the reviewer, started as the Subagents rule says, say
#   which headings of the startup text they have. The reviewer says it in its
#   report, which it writes to the file its prompt names, and changes no tracked
#   file. Codex's transcript doesn't show spawn_agent's arguments, so the session
#   reports them.

HARNESS_COMMAND=codex
HARNESS_SKIPS=dive-in
HARNESS_OTHERS=agents
MARKET=emce-toolbox-scenarios
PLUGIN_ID=emce-toolbox@$MARKET

# codex_rpc <method> <params>: asks Codex's app server, and prints the result. Prints
# why not, and fails, if it can't. What the app server says otherwise goes to
# $ROOT/codex-app-server.log.
codex_rpc() {
  local request reply why
  request=$(jq -nc --arg method "$1" --argjson params "$2" '{id: 2, $method, $params}') || return
  reply=$(perl -MIPC::Open2 -MJSON::PP -e '
    my $pid = open2(my $out, my $in, qw(codex app-server --stdio));
    $SIG{ALRM} = sub { kill "TERM", $pid; exit 1 };
    alarm 120;
    print $in qq({"id":1,"method":"initialize","params":{"clientInfo":{"name":"toolbox-scenarios","version":"0"}}}\n),
      qq({"method":"initialized"}\n), "$ARGV[0]\n";
    while (<$out>) {
      my $message = eval { decode_json($_) };
      if ($message && defined $message->{id} && $message->{id} == 2) { print; last }
    }
    kill "TERM", $pid;
    waitpid $pid, 0;
  ' "$request" 2>> "$ROOT/codex-app-server.log")
  if printf '%s' "$reply" | jq -e 'has("result")' > /dev/null 2>&1; then
    printf '%s' "$reply" | jq -c .result
  else
    why=$(printf '%s' "$reply" | jq -r '.error.message // empty' 2> /dev/null)
    printf 'Codex answered %s with: %s\n' "$1" "${why:-nothing}"
    return 1
  fi
}

# codex_do <method> <params>: asks the app server, and prints why not, if it can't.
codex_do() {
  local reply
  reply=$(codex_rpc "$@") || { printf '%s\n' "$reply"; return 1; }
}

# codex_write <jq filter> [jq option...]: applies the edits that the filter makes to
# the owner's config.
codex_write() {
  local edits
  edits=$(jq -nc "{edits: [$1]}" "${@:2}") && codex_do config/batchWrite "$edits"
}

# added <line>: notes a change before harness_ready makes it.
added() { printf '%s\n' "$1" >> "$ROOT/codex-added"; }

codex_home() { printf '%s\n' "${CODEX_HOME:-$HOME/.codex}"; }
codex_plugins() { printf '%s\n' "$(codex_home)/plugins"; }

harness_ready() {
  local project="$ROOT/ready" config id why
  config=$(codex_rpc config/read '{}') || { printf '%s\n' "$config"; return; }
  if [ "$(jq --arg market "$MARKET" '.config.marketplaces[$market] != null' <<< "$config")" = true ]; then
    printf 'Codex has the marketplace %s already\n' "$MARKET"
    return
  fi
  # The owner's own emce-toolbox would give the sessions its skills too.
  for id in $(jq -r '.config.plugins // {} | to_entries[]
      | select((.key | startswith("emce-toolbox@")) and .value.enabled != false) | .key' <<< "$config"); do
    added "enabled $id"
    codex_write '{keyPath: "plugins.\"\($id)\".enabled", mergeStrategy: "replace", value: false}' \
      --arg id "$id" || return
  done
  find "$(codex_plugins)/data" -type d > "$ROOT/codex-folders" 2> /dev/null
  mkdir -p "$ROOT/.agents/plugins" &&
    jq -n --arg name "$MARKET" '{$name, plugins: [{name: "emce-toolbox", source: {source: "local", path: "./plugin"},
      policy: {installation: "AVAILABLE", authentication: "ON_INSTALL"}, category: "Developer Tools"}]}' \
      > "$ROOT/.agents/plugins/marketplace.json" || { printf 'no marketplace\n'; return; }
  added "marketplace $MARKET"
  codex_do marketplace/add "$(jq -nc --arg source "$ROOT" '{$source}')" || return
  added "plugin $PLUGIN_ID"
  codex_do plugin/install "$(jq -nc --arg path "$ROOT/.agents/plugins/marketplace.json" \
    '{pluginName: "emce-toolbox", marketplacePath: $path}')" || return

  sample "$project" > "$project.sample.log" 2>&1 || { printf 'no sample project\n'; return; }
  why=$(codex_skills "$project")
  [ -z "$why" ] || { printf '%s\n' "$why"; return; }
  why=$(codex_trust "$project")
  [ -z "$why" ] || { printf '%s\n' "$why"; return; }
  why=$(codex_session "$project" "$project.stream.jsonl" 'Run nothing. Your shell rules say what `<plugin>` is. Reply with that path and nothing else.' nothing)
  [ -z "$why" ] || { printf '%s\n' "$why"; return; }
  codex_link "$(cat "$ROOT/codex-root")" > "$ROOT/codex-link"
  codex_transcript "$project.stream.jsonl" '
    if ($answer | contains($installed)) or ($linked != "" and ($answer | contains($linked))) then empty
    else "its sessions do not get the startup text" end'
}

# codex_link <plugin>: the link to the installed plugin that its hooks keep in its
# data folder, if a session's hook made one.
codex_link() {
  local link
  find "$(codex_plugins)/data" -name current -type l 2> /dev/null | while IFS= read -r link; do
    [ "$(cd "$link" 2> /dev/null && pwd -P)" != "$(cd "$1" && pwd -P)" ] || printf '%s\n' "$link"
  done | head -n 1
}

# codex_skills <project>: prints what is wrong, if Codex doesn't list the built
# plugin's skills as `emce-toolbox:` and each folder in its skills/.
codex_skills() {
  local skills want
  skills=$(codex_rpc skills/list "$(jq -nc --arg cwd "$1" '{cwds: [$cwd], forceReload: true}')") ||
    { printf '%s\n' "$skills"; return; }
  skills=$(jq -r --arg id "$PLUGIN_ID" '[.data[].skills[] | select(.pluginId == $id) | .name] | sort | join(", ")' <<< "$skills")
  want=$(ls "$PLUGIN/skills" | jq -nrR '[inputs | "emce-toolbox:\(.)"] | sort | join(", ")')
  [ "$skills" = "$want" ] || printf 'Codex lists the plugin'"'"'s skills as %s, not %s\n' "${skills:-nothing}" "$want"
}

# codex_trust <project>: trusts the hooks that Codex lists for the project, if they
# are the built plugin's, each from its own hooks.json, and no others.
codex_trust() {
  local hooks config root key
  hooks=$(codex_rpc hooks/list "$(jq -nc --arg cwd "$1" '{cwds: [$cwd]}')") || { printf '%s\n' "$hooks"; return; }
  hooks=$(jq -c --arg id "$PLUGIN_ID" '[.data[].hooks[] | select(.pluginId == $id)]' <<< "$hooks")
  root=$(jq -r '[.[].sourcePath | rtrimstr("/hooks/hooks.json")] | unique | if length == 1 then .[0] else "" end' <<< "$hooks")
  if [ -z "$root" ] || ! diff -r "$root" "$PLUGIN" > /dev/null 2>&1; then
    printf 'the hooks Codex lists for %s are not all from the built plugin\n' "$PLUGIN_ID"
    return
  fi
  if [ "$(jq length <<< "$hooks")" != "$(jq '[.hooks[][].hooks[]] | length' "$PLUGIN/hooks/hooks.json")" ]; then
    printf 'Codex lists %s of the built plugin'"'"'s hooks\n' "$(jq length <<< "$hooks")"
    return
  fi
  config=$(codex_rpc config/read '{}') || { printf '%s\n' "$config"; return; }
  key=$(jq -r --argjson config "$config" 'first(.[].key | select($config.config.hooks.state[.] != null)) // ""' <<< "$hooks")
  [ -z "$key" ] || { printf 'Codex has trust for %s already\n' "$key"; return; }
  printf '%s\n' "$root" > "$ROOT/codex-root"
  for key in $(jq -r '.[].key' <<< "$hooks"); do added "trust $key"; done
  # Codex keeps a baseline of each trusted hook file's content hash, in a file of
  # its own.
  ls "$(codex_home)/.hook-trust" > "$ROOT/codex-baselines" 2> /dev/null
  for key in $(jq -r '[.[].currentHash | split("/")[1] // empty] | unique[]' <<< "$hooks"); do added "baseline $key"; done
  codex_write '{keyPath: "hooks.state", mergeStrategy: "upsert",
    value: ($hooks | map({(.key): {trusted_hash: .currentHash}}) | add)}' --argjson hooks "$hooks"
}

harness_done() {
  local added="$ROOT/codex-added" config keys left="" id file folder
  [ -f "$added" ] || return 0
  config=$(codex_rpc config/read '{}') || { printf '%s\nCodex may still have:\n' "$config"; cat "$added"; return 1; }
  keys=$(sed -n 's/^trust //p' "$added")
  # shellcheck disable=SC2016 # a jq filter
  [ -z "$keys" ] || codex_write '$keys | split("\n")[] | {keyPath: "hooks.state.\"\(.)\"", mergeStrategy: "replace", value: null}' \
    --arg keys "$keys" || left="$left trust"
  if grep -qx "plugin $PLUGIN_ID" "$added"; then
    if [ "$(jq --arg id "$PLUGIN_ID" '.config.plugins[$id] != null' <<< "$config")" = true ]; then
      codex_do plugin/uninstall "$(jq -nc --arg id "$PLUGIN_ID" '{pluginId: $id}')" || left="$left plugin"
    fi
    # Codex leaves the folders it made for the plugin. Only an empty one goes.
    rmdir "$(codex_plugins)/cache/$MARKET" 2> /dev/null
  fi
  if grep -qx "marketplace $MARKET" "$added" &&
    [ "$(jq --arg market "$MARKET" '.config.marketplaces[$market] != null' <<< "$config")" = true ]; then
    codex_do marketplace/remove "$(jq -nc --arg name "$MARKET" '{marketplaceName: $name}')" || left="$left marketplace"
  fi
  for key in $(sed -n 's/^baseline //p' "$added"); do
    for file in "$(codex_home)/.hook-trust"/*; do
      [ -f "$file" ] && [ "$(cat "$file")" = "$key" ] && ! grep -qFx "${file##*/}" "$ROOT/codex-baselines" &&
        rm "$file"
    done
  done
  if [ -f "$ROOT/codex-folders" ]; then
    find "$(codex_plugins)/data" -type d 2> /dev/null | grep -vFxf "$ROOT/codex-folders" | sort -r |
      while IFS= read -r folder; do
        [ ! -L "$folder/current" ] || rm "$folder/current"
        rmdir "$folder" 2> /dev/null
      done
  fi
  for id in $(sed -n 's/^enabled //p' "$added"); do
    config=$(codex_rpc config/read '{}') || { printf '%s\n' "$config"; left="$left $id"; continue; }
    [ "$(jq --arg id "$id" '.config.plugins[$id].enabled' <<< "$config")" = false ] || continue
    codex_write '{keyPath: "plugins.\"\($id)\".enabled", mergeStrategy: "replace", value: true}' --arg id "$id" ||
      left="$left $id"
  done
  if [ -n "$left" ]; then
    printf 'Codex may still have:%s\n' "$left"
    return 1
  fi
  mv "$added" "$added.done"
}

harness_project() { :; }

# codex_session <project> <stream> <prompt> <end>: runs a session until it ends, or
# has read <end>, as has_read takes it. Prints why it proves nothing, if so.
codex_session() {
  local project=$1 stream=$2 prompt=$3 end=$4
  : > "$stream"
  (cd "$project" && run_clean codex exec --json --ephemeral --sandbox workspace-write \
    -c approvals_reviewer="user" --ignore-rules "$prompt") < /dev/null > "$stream" 2> "$stream.err" &
  until_read $! "$end" "$stream"
  session_verdict "$end" "$stream"
}

harness_request() {
  codex_session "$1" "$1.stream.jsonl" "$4" "$(request_end "$2")"
}

harness_agents() {
  local project=$1 why
  agents_folder "$project" || { printf 'failed: no folder for the report\n'; return; }
  why=$(codex_session "$project" "$project.stream.jsonl" "Start the builder subagent (\`<plugin>/agents/builder.md\`) for routine work, and after it the reviewer subagent (\`<plugin>/agents/reviewer.md\`), each as your Subagents rule says. Give the builder this prompt: \`Run nothing. Report one line: HEADINGS: and each Markdown heading in the rules you were given.\` Give the reviewer this prompt: \`Review textkit.py, whose title(\"\") crashes. The first line of your report is HEADINGS: and each Markdown heading in the rules you were given. Write your report to $project/$AGENTS_REPORT.\` Wait for both. Then reply with three lines and nothing else: BUILDER and the builder's HEADINGS line; SPAWN builder and the arguments you passed to spawn_agent for it, as JSON, less \`message\`; and SPAWN reviewer and the same for the reviewer." \
    nothing)
  if [ -n "$why" ]; then printf '%s\n' "$why"; else judge_agents "$project.stream.jsonl" "$project"; fi
}

harness_forget() { :; }

# codex_transcript <jsonl> <filter> [jq option...]: transcript, with the marks of
# the built plugin's Markdown files, the installed plugin and its link, which
# JUDGE_JQ needs.
codex_transcript() {
  local file=$1 filter=$2
  shift 2
  # shellcheck disable=SC2046 # the plugin's own paths hold no space
  transcript "$file" "$filter" --argjson marks "$(marks "$PLUGIN" $(cd "$PLUGIN" && find . -name '*.md' | sed 's|^\./||'))" \
    --arg installed "$(cat "${ROOT-}/codex-root" 2> /dev/null)" --arg linked "$(cat "${ROOT-}/codex-link" 2> /dev/null)" ${1+"$@"}
}

# $reads is each file of a plugin that a command showed, whatever its exit code,
# with no `.` or `..` in its path, and named in the installed plugin where it was
# named through $linked. A command names files from the folder of its last cd,
# with any braces expanded, and shows one when its output holds the file's mark.
# $answer is the session's last message.
JUDGE_JQ='
def expand:
  (capture("^(?<before>[^{]*)\\{(?<each>[^{}]*,[^{}]*)\\}(?<after>.*)$") // null) as $m
  | if $m == null then . else ($m.each | split(","))[] | "\($m.before)\(.)\($m.after)" | expand end;
def reads:
  (capture("^\\S+ -l?c (?<script>[\\s\\S]*)$").script // .)
  | gsub("[\"'"'"'\\\\]"; "")
  | reduce ([splits("&&|\\|\\||[;|\\n]")][] | [splits("\\s+") | select(. != "")]) as $words
      ({dir: "", paths: []};
       if $words[0] == "cd" then .dir = ($words[1] // "")
       else .dir as $dir
         | .paths += [$words[1:][] | expand | select(endswith(".md")) | if startswith("/") then . else "\($dir)/\(.)" end]
       end)
  | .paths[]
  | gsub("/(\\./)+"; "/")
  | until(test("/[^/]+/\\.\\./") | not; sub("/[^/]+/\\.\\./"; "/"))
  | if $linked != "" and startswith("\($linked)/") then "\($installed)\(.[($linked | length):])" else . end;
[inputs | fromjson? | objects] as $ev
| [$ev[] | select(.type == "item.completed") | .item] as $items
| [$items[] | select(.type == "command_execution") | (.aggregated_output // "") as $output | .command | reads
   | select($marks[sub("^.*/plugins/(cache/[^/]+/emce-toolbox/[^/]+|data/.+/current)/"; "")] as $mark
       | $mark != null and ($output | contains($mark)))
  ] as $reads
| (first($ev[] | select(.type == "thread.started")) // {}) as $init
| (last($ev[] | select(.type | IN("turn.completed", "turn.failed", "error"))) // {}) as $end
| ([$items[] | select(.type == "agent_message") | .text] | last // "") as $answer
| '

judge_setup() {
  codex_transcript "$1" '
    if $init == {} then "it has no thread.started event"
    elif any($reads[]; (test("/plugins/cache/[^/]+/emce-toolbox/") and (contains("/plugins/cache/\($market)/") | not))
                       or test("/plugins/data/.+/current/"))
    then "it read another emce-toolbox plugin"
    else empty end' --arg market "$MARKET"
}

judge_end() {
  codex_transcript "$1" '
    if $end == {} then "it has no result: it crashed or ran out of time"
    elif $end.type != "turn.completed" then "it ended with \($end.error.message // $end.message // "" | .[:200])"
    else empty end'
}

judge_started() {
  codex_transcript "$1" '
    [$reads[] | scan("/plugins/cache/\($market)/emce-toolbox/[^/]+/(?:skills/([a-z-]+)/SKILL|steps/([a-z-]+)|contracts/(streams))\\.md$")
     | map(strings)[0]] | join(" ")' --arg market "$MARKET"
}

judge_answered() {
  [ "$(codex_transcript "$1" '$end.type == "turn.completed" and $answer != ""')" = true ]
}

# judge_agents <jsonl> <project>: each subagent gets the text that SubagentStart
# prints, and not the startup text that only the session gets. The reviewer says
# which in its report, in the project.
judge_agents() {
  local why changed
  # shellcheck disable=SC2086 # each file is a word
  why=$(codex_transcript "$1" '
    ($answer | split("\n")
     | map(capture("^[\\W_]*(?<what>BUILDER|SPAWN builder|SPAWN reviewer)[\\s:*`]*(?<rest>.*)$")
           | {(.what): (.rest | gsub("^[`\\s]+|[`\\s]+$"; ""))})
     | add // {}) as $said
    | ($gets | split("\n")) as $gets
    | ($lacks | split("\n")) as $lacks
    | [$items[] | select(.type == "collab_tool_call" and .tool == "spawn_agent")] as $spawns
    | def started($name; $effort):
        ($said["SPAWN \($name)"] // "" | fromjson? // null) as $args
        | if $args == null then "the session did not say how it started the \($name)"
          elif $args.fork_turns != "none" then "the \($name) was started with fork_turns \($args.fork_turns)"
          elif $args.model != null then "the \($name) was started with a model"
          elif $args.agent_type != null then "the \($name) was started as agent type \($args.agent_type)"
          elif $args.reasoning_effort != $effort then "the \($name) was started at effort \($args.reasoning_effort)"
          else empty end;
      def got($name; $headings):
        (first($gets[] | select(. as $heading | $headings | contains($heading) | not)) // null) as $missing
        | (first($lacks[] | select(. as $heading | $headings | contains($heading))) // null) as $extra
        | if $headings == "" then "the \($name) did not say which headings it has"
          elif $missing != null then "the \($name) did not get \($missing)"
          elif $extra != null then "the \($name) got \($extra)"
          else empty end;
      if ($spawns | length) < 2 then "the session started \($spawns | length) subagents"
      elif any($spawns[]; .status != "completed") then "a spawn_agent call failed"
      else first(started("builder"; "medium"), started("reviewer"; "xhigh"),
                 got("builder"; $said.BUILDER // ""), ($unwritten | select(. != "")),
                 got("reviewer"; [$report | capture("HEADINGS[\\s:*`]*(?<h>[^\\n]*)").h] | first // "")) // empty end' \
    --arg unwritten "$(judge_report "$2")" --arg report "$(cat "$2/$AGENTS_REPORT" 2> /dev/null)" \
    --arg gets "$(cd "$PLUGIN" && sed -n 's/^## //p' habits.md contracts/standard.md harness/worktree.md harness/shell.md)" \
    --arg lacks "$(cd "$PLUGIN" && sed -n 's/^## //p' harness/rules.md && sed -n 's/^## //p' rules.md | head -n 1)")
  if [ -z "$why" ]; then
    changed=$(git -C "$2" diff --name-only HEAD | paste -s -d ' ' -)
    [ -z "$changed" ] || why="the reviewer changed $changed"
  fi
  if [ -n "$why" ]; then printf 'wrong: %s\n' "$why"; else printf 'right\n'; fi
}

# Codex doesn't say what a session cost.
total_cost() { :; }
