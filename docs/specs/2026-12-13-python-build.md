# Build the plugins with Python, from TOML

Status: approved 2026-12-13

## What

Port `tools/build` and `tools/release` from bash and perl to Python. Move the
words that fill gaps into one `gaps.toml`, and each harness's `forms`, `takes`
and `branch` into one `<harness>/build.toml`. The plugins built afterwards are
byte-identical to those built before, apart from the `README.md` edits that this
work makes.

## Why

- The fills are 123 files in four folders, and 49 of them are empty or 20 bytes or
  less. A fill is in `<harness>/gaps/`, or in `common/gaps/` when `takes` names it.
  So reading one gap across the harnesses takes up to three files and two `takes`
  lists.
- A harness's settings use three line formats. In `forms`, a tab and a trailing
  space carry meaning and can't be seen.
- Nothing fails when a form stops matching, so a form can go dead unnoticed.
- TOML needs a reader. Python has one built in, `tomllib`, so the tools move to
  Python rather than mix three languages in one script.
- The owner will keep shaping this plugin, so the build must be clean and robust.

## Decisions

The owner's:

1. Port `tools/build` to Python.
2. Use TOML: one `gaps.toml`, and a settings file in each harness's folder.
3. Snapshot the built plugins before any change. After each group, the new build
   must match the snapshot. **A difference goes to the owner, with its cause and
   the fix you'd make, before the build changes to force a match.** This replaces
   the build skill's "don't wait for the owner" for this case only.
4. The test suite stays solid: every fault that a test catches today is still
   caught.
5. Update every document that describes what changes.
6. No shortcuts.

The author's calls:

- **Port `tools/release` too,** so that `tools/` holds one language.
- **Two groups:** first a pure port, with the formats as they are and today's
  tests unchanged, so those tests prove it; then the change of formats.
- **The settings file is `<harness>/build.toml`,** not `harness.toml`: it says how
  that harness's plugin is built and released.
- **Python 3.14 or later.** It is the oldest Python the suite runs on: 3.14.4 on the
  Linux test machine, and 3.15.2 on macOS. So every run on Linux checks the floor.
  A floor of 3.11 would need a run on 3.11, which neither machine has, and
  nothing would keep checking it. CI with a 3.11 job could lower it later.
- **`gaps.toml` and `build.toml` are TOML 1.0.** Python 3.15's `tomllib` also reads
  TOML 1.1, and 3.14's doesn't, so the run on Linux proves it.
- **Each tool is one file, with the standard library only.** Tests copy a tool by
  its file, as they do now, and no imported module writes a `__pycache__` folder
  into a source tree the tests check.
- **The build fills Markdown as bytes,** as perl does today. A file that isn't
  UTF-8 passes through as it does now, and "space" means ASCII space. Text from
  TOML goes in as UTF-8.
- **The release runs the build first,** and then reads `branch` from the
  `build.toml` it unpacked. So only the build checks what `build.toml` holds, and
  the release checks only that `branch` names a branch. When `HEAD` has a build
  problem and a bad branch too, the build's problems print.
- **A harness is a folder at the top with `plugin/` in it.** The build needs
  `build.toml` only in the harness it builds. `gaps.toml` may name any harness.
  `gaps.toml` is optional, as `<harness>/gaps/` is now: without it, nothing is
  filled.
- **A key in `gaps.toml` joins harness names with exactly `, `.** Anything else is
  read as one name, so `"antigravity,codex"` is no harness.
- **Takes repeated in a list count once,** as `sort -u` does today.
- **The release unpacks `HEAD` by piping `git archive` to `tar`,** as today, so
  unpacking adds no difference.
- **The tests stay in bash and black-box.** One helper in `tests/lib.sh` reads TOML
  for them.
- **Codex's plain git commands keep their test.**
  `test_codex_commands_that_leave_the_sandbox_are_plain_and_match_a_rule`, in
  `tests/test-git-steps.sh`, already fails when Codex's text keeps `git -C` on a
  command that writes. No second test is added.
- **No CI.** The owner runs the suite by hand on macOS and on Linux, as `AGENTS.md`
  says, and choosing a CI service is the owner's call, apart from this work.

## Outside facts

| Fact | Shown by | Checked |
|---|---|---|
| `tomllib` is in Python 3.11 and later, and not in 3.9. macOS's own `/usr/bin/python3` is 3.9.6 | `python3 -c 'import tomllib'` works with 3.15.2 on macOS and 3.14.4 on the Linux test machine. `/usr/bin/python3 -c 'import tomllib'` fails with `ModuleNotFoundError` | 2026-12-13 |
| Python 3.15's `tomllib` reads TOML 1.1, and 3.14's doesn't | A file holding `forms = [` / `  { from = "a",` / `    to = "b", },` / `]` (an inline table across lines, with a trailing comma) loads on 3.15.2, and fails on 3.14.4 with `Invalid initial character for a key part` | 2026-12-13 |
| `tomllib` fails on a key set twice and on an unquoted value, and keeps a `#` inside a quoted string | `tomllib.loads("a = 'x'\na = 'y'")` raises `Cannot overwrite a value`; `tomllib.loads("a = no")` raises `Invalid value`; `tomllib.loads("a = 'b # c'")` gives `{'a': 'b # c'}` | 2026-12-13 |
| All 123 fill files survive TOML byte-for-byte as literal strings, with a harness pair as one key, `"antigravity, codex"` | Convert each fill as the conversion below says, and read it back with `tomllib`. The snapshot comparison proves it again | 2026-12-13 |
| Python started through a symlink on `PATH`, as `path_without` in `tests/lib.sh` makes, finds `tomllib` | `ln -s "$(command -v python3)" <dir>/python3`, then `PATH=<dir>:/usr/bin:/bin python3 -c 'import tomllib'` | 2026-12-13 |
| `git diff --no-index --exit-code <a> <b>` exits 1 on a changed file, a changed executable bit or a missing file, and 0 on identical trees. With `--summary` it exits 0 even when they differ | Two trees that differ in those three ways, and a copy made with `cp -pR` | 2026-12-13 |
| Perl stays a dependency: offline tests use it. No plugin file uses perl or Python | `grep -rln perl shared common */plugin tests` names only test files, among them `tests/test-claude-review.sh` and `tests/test-git-steps.sh` | 2026-12-13 |

## Build outline

### Size

Small: five tasks in two groups.

### The snapshot

Before the first task, with nothing changed, build each harness with the base
commit's `tools/build`:

```bash
tools/build claude-code ".toolbox/<name>/snapshot/claude-code"
tools/build antigravity ".toolbox/<name>/snapshot/antigravity"
tools/build codex ".toolbox/<name>/snapshot/codex"
```

After each group, build each harness to `.toolbox/<name>/after-<group>/<harness>`
and compare. `README.md` ships as the source's `README.md`, which this work edits,
so the comparison takes the current one into the snapshot first:

```bash
cp README.md ".toolbox/<name>/snapshot/<harness>/README.md"
git diff --no-index --exit-code ".toolbox/<name>/snapshot/<harness>" ".toolbox/<name>/after-<group>/<harness>"
```

Exit 0 for all three passes. Anything else follows the owner's decision 3. After
group 2, also build each harness on Linux into
`.toolbox/<name>/after-2-linux/<harness>`, and compare it the same way.

### Shape

**Units**

| Unit | Responsibility | Interface | Home | Tasks |
|---|---|---|---|---|
| The build | Makes one harness's plugin | `tools/build <harness> [<out>]`. Prints `plugin=<full path>` and exits 0, or prints a `fail <reason>` line for each problem, exits 1 and leaves no new files | `tools/build` | 1.1, 2.1, 2.2, 2.3 |
| Reading the settings | Reads and checks the built harness's `build.toml` | A function in the build that gives the branch, the takes and the forms, or the problems | `tools/build` | 2.1 |
| Reading the fills | Reads and checks the whole of `gaps.toml`, and gives one harness's fills | A function in the build that gives `{gap name: text}` for the harness, or the problems | `tools/build` | 2.2 |
| Filling | Writes the forms, then fills the gaps, in one Markdown text | A function in the build that takes the text as bytes, the forms and the fills, and gives the filled bytes and how many replacements each form made | `tools/build` | 1.1, 2.3 |
| The release | Commits one harness's built plugin to its branch | `tools/release <harness>`. Prints `branch=<branch> commit=<hash>`, or `fail <reason>` lines, exits 1 and changes no branch | `tools/release` | 1.2, 2.1 |
| `toml_json <file>` | Prints a TOML file as JSON, for `jq` | A helper in the tests | `tests/lib.sh` | 2.1, 2.2 |

**Data formats**

- `gaps.toml`, at the top of the repository. Tasks 2.2 and 2.3.
  - A table for each gap: `[<name>]`, with a name of lowercase letters, digits
    and hyphens. A table holds at least one key.
  - In it, a key names one harness, or several joined by `, `, such as
    `"antigravity, codex"`. Its value is text.
  - A harness's fill is that text, less one final newline.
  - Every harness whose shared or taken Markdown has the gap is named once in its
    table, even when its fill is empty. No harness is named for a gap that none
    of its Markdown has.
- `<harness>/build.toml`. Tasks 2.1, 2.2 and 2.3. Each key is optional, and no
  other key is allowed:
  - `branch`: text. The release branch, which defaults to the harness's name.
    Only `codex` sets it, to `codex-plugin`.
  - `takes`: a list of paths under `common/`.
  - `forms`: a list of `{ from = '…', to = '…' }`, each on one line, applied in
    order, as the lines of `forms` are today. `from` and `to` are each one line of
    text, and `from` isn't empty.

**New rules, and the unit that owns each**

- The harness being built has a `build.toml`, and what it may hold: the build.
- What `gaps.toml` may hold, checked over the whole file for any build: the build.
- Whether `branch` names a branch: the release.
- A form that makes no replacement fails the build: the build.
- The tools need Python 3.14 or later, use only its standard library, and are one
  file each. The two TOML files are TOML 1.0: `AGENTS.md`.

**Unwieldy files:** none. `tests/test-build.sh` grows from 374 lines to about
480, which still reads at once.

**Copied or tangled code:** the fill step is perl inside a bash script, and the
port removes that mix. `layers_takers` in `tests/test-layers.sh` reads `takes` by
copying the build's parsing. Afterwards it reads `build.toml` through `toml_json`
and `jq`, so no parsing is copied.

**How tests control input:** each test writes a stand-in source tree under
`TEST_TMP`, as `bd_setup` and `rl_setup` do now. No test needs a clock or an
outside service.

### Groups

**Group 1: the port.** The formats and every output stay as they are. The tests
that exist now don't change, and they pass. The new tests in 1.1 pin today's
behavior where a port is likely to go wrong. Each passes on the bash build first,
and is then seen failing once, by breaking the port on purpose.

| Task | Change | Files |
|---|---|---|
| 1.1 | `tools/build` in Python: the same interface, checks, messages and their order, and the same output | `tools/build`, `tests/test-build.sh` (new tests only), `AGENTS.md`, `README.md` |
| 1.2 | `tools/release` in Python: the same interface, checks and messages | `tools/release` |

**Group 2: the formats.**

| Task | Change | Files |
|---|---|---|
| 2.1 | `<harness>/build.toml` replaces `<harness>/forms`, `<harness>/takes` and `codex/branch`. The build and the release read it. Its `takes` still lists `gaps/…` paths until 2.2 | `claude-code/build.toml`, `antigravity/build.toml`, `codex/build.toml`; removes `antigravity/forms`, `codex/forms`, `*/takes` and `codex/branch`; `tools/build`, `tools/release`, `tests/lib.sh`, `tests/test-build.sh`, `tests/test-release.sh`, `tests/test-layers.sh`, `AGENTS.md` |
| 2.2 | `gaps.toml` replaces every fill file, and `takes` loses its `gaps/…` paths | `gaps.toml`; removes `claude-code/gaps/`, `antigravity/gaps/`, `codex/gaps/` and `common/gaps/`; `*/build.toml`, `tools/build`, `tests/test-build.sh`, `tests/test-release.sh`, `tests/test-layers.sh`, `AGENTS.md`, `README.md` |
| 2.3 | A form that makes no replacement fails the build | `tools/build`, `tests/test-build.sh`, `AGENTS.md` |

A script that writes `build.toml` and `gaps.toml` from the files they replace is
throwaway. It stays outside the repository. Its output is checked by the snapshot.
It writes:

- gaps in alphabetical order, and within a gap the keys in the order
  `claude-code`, `antigravity`, `codex`. A key naming several harnesses goes where
  the first of them would;
- a joined key only where one file in `common/gaps/` fills that gap for those
  harnesses today. Identical text in separate harness files stays under separate
  keys, as the sources keep it;
- `'…'` for one line without an apostrophe, `'''…'''` on one line for one with an
  apostrophe, and `'''`, a line break, the text, a line break and `'''` for
  several lines. It writes `''` for an empty fill.

**Documents**, each in the task that makes it true:

- 1.1 — `AGENTS.md`, "Building and testing": the tools need Python 3.14 or later,
  with only its standard library, and on Linux the tests need `git`, `jq`, `perl`
  and `python3`. The bash 3.2 rule stays for the plugin's scripts and the tests.
  `README.md`: each place that runs `tools/build` says that it needs Python 3.14
  or later.
- 2.1 — `AGENTS.md`: the layout table, the `tools/build` bullet, "Forms", the
  sentence on Codex's branch, and "Releases".
- 2.2 — `AGENTS.md`: the layout table, the `tools/build` bullet, and "Gaps", which
  says the file is TOML 1.0. `README.md`, "Changing it": a row for `gaps.toml`.
- 2.3 — `AGENTS.md`, "Forms": a form that matches nothing fails the build.
- Header comments in `tools/build`, `tools/release` and `tests/test-layers.sh`
  stay true, in each task that changes them.
- On merge — `CLAUDE.local.md` says that the Linux test machine has `python3`
  too. Git ignores the file, so it is only in the main checkout, and the session
  that merges the build updates it there.
- Specs and reports under `docs/` are records, and don't change.

### Marked risks

| Task | Risk |
|---|---|
| 1.1 | Data loss: the build deletes and replaces `.build/<harness>`, and writes through a temporary folder. A wrong path deletes the wrong folder |
| 1.2 | Data loss: the release force-moves a branch, with a private index |
| 2.1 | Data loss: the release now takes the branch it force-moves from `build.toml` |

### Checks

| Requirement | Check | Run by |
|---|---|---|
| The plugins match the snapshot | The comparison above, after group 1, after group 2, and on Linux after group 2 | The build session |
| The port keeps today's behavior | Group 1 leaves every existing test as it is, and the whole suite passes on macOS and Linux | Test |
| The tools work on their oldest Python, and the TOML files are TOML 1.0 | The whole suite on Linux, with Python 3.14.4 | Test |
| Today's faults are still caught after the change of formats | Each test that group 2 rewrites keeps what its assertions mean, with the same expected values where the output doesn't change. The reviewer compares the old and new tests, assertion by assertion | Review |
| Each new refusal, and the form guard | A test for each new or changed message below, written first and seen failing | Test |
| A harness pair's key fills both, and a fill keeps a leading or trailing space | `tests/test-build.sh` | Test |
| A problem in the structure of `gaps.toml` fails the build of any harness, even one it doesn't name | `tests/test-build.sh` | Test |
| Codex's git commands that write stay plain | `test_codex_commands_that_leave_the_sandbox_are_plain_and_match_a_rule`, as it is | Test |
| The release reads its branch from `build.toml` after the build, and ignores an uncommitted one | `tests/test-release.sh` | Test |
| An older Python fails cleanly | On macOS, `/usr/bin/python3 tools/build claude-code` and `/usr/bin/python3 tools/release claude-code` print their `needs Python` line | The build session, as a hand check |
| The manifests still pass | `claude plugin validate .`, `claude plugin validate .build/claude-code` and `agy plugin validate --strict .build/antigravity` | The build session |
| The documents are current | No document outside `docs/` names `<harness>/gaps/`, `common/gaps/`, `forms`, `takes` or `<harness>/branch` as files, or says the tools are bash | Review |

**Finished** means:

- all five tasks are done;
- both comparisons and the Linux one pass, or the owner ruled on each difference;
- the suite passes on macOS and Linux, and the manifests validate;
- the documents are current, and `CLAUDE.local.md` once the build merges.

No plugin text changes, so no version is raised, and nothing is released.

### Exact values

- Python 3.14 or later, with only its standard library. Each tool starts with
  `#!/usr/bin/env python3`, and checks the version before it imports `tomllib`.
  It uses no syntax that Python 3.9 can't parse, so that this check runs on
  macOS's own `python3`.
- With an older Python: `fail tools/build needs Python 3.14 or later, not <version>`,
  or `fail tools/release …` likewise, and exit 1.
- The tools' arguments, their output lines, and exit codes 0 and 1 don't change.
- Group 1 keeps every message, and its order, as `tools/build` and
  `tools/release` print them today.
- Group 2 keeps every message of today's build and release, except those that
  the next two tables change, remove or add.
- Group 2 changes or removes these:

  | Today | After |
  |---|---|
  | `fail <harness>/takes names <path>, which common/ doesn't hold` | `fail <harness>/build.toml takes <path>, which common/ doesn't hold` |
  | `fail <harness>/gaps/<name>.md fills no gap` | `fail gaps.toml fills {{<name>}} for <harness>, whose text has no such gap` |
  | `fail <harness> fills {{<name>}} twice` | `fail gaps.toml names <harness> twice for {{<name>}}` |
  | `fail <harness>/branch names no branch` | `fail <harness>/build.toml names no branch` |
  | `fail cannot read <harness>/branch`, from the release | Gone: the build reads `build.toml` first |
  | `fail common/gaps/<path> fills no gap` | Gone |
  | `fail <harness>/forms line <n> isn't a form, a tab and what replaces it` | Gone |

- Group 2 adds these. `<n>` counts a harness's forms from 1:

  | Message | When |
  |---|---|
  | `fail <harness> has no build.toml` | The harness being built has no `build.toml` |
  | `fail <file>: <the reader's message>` | `tomllib` can't read `gaps.toml` or `<harness>/build.toml`. Python words its message, so tests check only up to the colon |
  | `fail <harness>/build.toml has <key>, which is none of branch, takes and forms` | An unknown key |
  | `fail <harness>/build.toml: branch isn't text` | |
  | `fail <harness>/build.toml: takes isn't a list of text` | |
  | `fail <harness>/build.toml: forms isn't a list` | Such as `[forms]`, or `forms = 1` |
  | `fail <harness>/build.toml: form <n> isn't a from and a to, each one line of text` | Not a table, a key missing or extra, a value that isn't text, or a line break |
  | `fail <harness>/build.toml: form <n> replaces nothing` | An empty `from` |
  | `fail gaps.toml: <key> isn't a gap name` | A table's name breaks the gap name rule |
  | `fail gaps.toml: {{<name>}} isn't a table of fills` | Not a table, or a table with no keys |
  | `fail gaps.toml: {{<name>}} names <word>, which is no harness` | For each name in a key that isn't a harness |
  | `fail gaps.toml: {{<name>}} for <key> isn't text` | |
  | `fail <harness>/build.toml: form <n> matches nothing` | The form made no replacement in the harness's shared and taken Markdown |

- What each check covers: the structure of `gaps.toml`, which holds every message
  that starts `fail gaps.toml:` and `fail gaps.toml names <harness> twice`, is
  checked over the whole file, so any problem in it fails every build.
  `fail gaps.toml fills {{<name>}} for <harness>, …` is checked only for the
  harness being built, since it needs that harness's takes and Markdown.
- Problems print in this order:
  1. the arguments;
  2. a source folder that can't be read, which stops the build at once, as today;
  3. `<out> exists`;
  4. the problems of `build.toml`, then those of `gaps.toml`. If there are any,
     the build stops here;
  5. each file in two folders, then the takes, in path order;
  6. each Markdown file in path order, shared before taken, with its unfilled gaps
     and then its stray `{{`;
  7. each fill for no gap, by gap name;
  8. once nothing else failed, each form that matches nothing.

  Path order is the byte order of full paths, as `LC_ALL=C sort` gives.
  `cannot add`, `cannot write`, `cannot replace` and `cannot fill the gaps in`
  stop the build at once, as today.

### The inputs most likely to break it

| Input | Test |
|---|---|
| Only `\n` ends a line. Python's `splitlines()` also splits at `\r`, `\f`, `\u2028` and others | 1.1: shared Markdown with `\r`, `\f` and `\u2028` inside lines around gaps comes out with only the gaps changed |
| Space means ASCII space. In Python, `\S` and `strip()` on text count a no-break space as space | 1.1: a fill line of only a no-break space is indented, and a lone gap with a no-break space beside it keeps its line |
| Text that isn't ASCII passes through unchanged | 1.1: an em dash and an accented letter, in shared Markdown and in a fill |
| A new out that ends in `/`. Today `tools/build one newdir/` builds into `./newdir`, while Python's `os.path.basename('newdir/')` is empty | 1.1: that build makes `newdir` and prints its full path |
| Path order across folders. A nested path can sort before a top-level one, such as `contracts/a.md` before `rules.md`, which a walk of the folders doesn't give | 1.1: problems in both files print in byte order of their paths |
| A fill holding `$&`, `\1`, `\\n`, `%s` or `{{x}}` is inserted as written | `test_build_fills_gaps_as_they_are`, as it is |
| Forms chain in order, and touch only shared and taken Markdown | `test_build_writes_forms_before_gaps`, as it is in group 1, and with its forms in `build.toml` in 2.1 |
| A fill with a leading or trailing space, which two real fills have | 2.2 |
| An out path that is relative, has a space, exists, is a broken link, or exists and ends in `/` | The existing tests |
| A build run through the suite's `PATH` of symlinks | The whole suite |
| An uncommitted `build.toml` during a release | 2.1: `test_release_ignores_uncommitted_work` |
| `test_release_finds_codexs_manifest` copies only Codex's folder of the real sources. After 2.2, `gaps.toml` names the other two harnesses, which that copy would lack | 2.2: it copies `gaps.toml` and all three harness folders |
| A TOML file that uses TOML 1.1, which builds on macOS's 3.15 | The suite's run on Linux, with 3.14 |
