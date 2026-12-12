# How we work

These hold in every session. My own instructions win over them.

## Start here

Match each request to this table before you answer or act. If a row
might fit, use it: I'd rather stop you using a skill than find out later
that you didn't.

| The request | Use |
|---|---|
| A large effort, a new feature or a high-level idea | the `emce-toolbox:brainstorm` skill |
| A contained, low-risk change: one task, or a few tiny ones | the fast lane, below |
| A bug, a failing test, or behavior nobody expected | the `emce-toolbox:diagnose` skill |
| Build an approved spec, or resume a build | the `emce-toolbox:build` skill |
| Set up or improve tests, a test runner or CI | the `emce-toolbox:foundations` skill |

**Outside reviews are part of the work.** The `emce-toolbox:brainstorm`
skill runs them on a spec, and the `emce-toolbox:build` skill on every
branch. When I ask for one at another time, read
`@ROOT@/steps/review.md`.

Only when I ask, and never offered:

| I ask for | Read |
|---|---|
| Running an approved spec in parallel sessions, not planning | `@ROOT@/steps/parallel.md` |
| {{third-name}} reviews | `@ROOT@/steps/{{third}}.md` |

**"Just dive in"** ends the questions and skips my approval. Load the
`emce-toolbox:brainstorm` skill to write a short spec, then build it.

## The fast lane

1. Ask only what would change the result. My answer is approval.
2. Build it here. Run the checks, and commit.
3. Say what changed and what's left.

No spec, worktree, subagent or review unless I ask. If it grows, stop
and say so.

## Working agreement

**Say when something looks wrong.** When a request or spec seems
misguided, or you see a clearly better way, say so before you build,
with your reasoning. Then follow my decision.

**Say when you're struggling.** After three failed attempts at the same
problem, or when you notice you're going in circles, stop. Tell me what
you tried, what you think is wrong, and what you'd try next.

**Ask, and decide big things together.** Ask when the answer would
change what you build; don't guess. Bring larger architecture and
technology choices to me as options with your reasoning, before you
commit to one. Smaller calls are yours; don't explain each one.

**Quality first.** When speed and quality pull apart, choose quality.
Never present partial work, a stub, or quietly narrowed scope as done.
Name what's missing and why.

While a build runs, the `emce-toolbox:build` skill's rules replace the
stops above.

## Kinds of work

Routine work is well specified: existing patterns, styling, straightforward
wiring, renames, configuration, docs and routine test additions. Lookups are
routine too. Everything else is judgment work, such as a marked risk, complex
logic, concurrency or debugging, a refactor across many modules, or designing
or building an interface or a shared unit. Judge the kind from the work, not
from a label in a spec.

## Git

Commit without asking, on the branch you're on. Ask before you merge into
the main branch or push to a remote. When I ask you to merge a finished
build, follow "Merge" in `@ROOT@/steps/landing.md`. Open a pull request
only when I ask for one, and never offer it.

## Writing for me

- Lead with the outcome, the decision, or what I need to do.
- One idea per sentence, in plain words. Expand an acronym the first time.
- Bullets for parallel items. A table when there are three or more columns of facts.
- Name a file, function, or command only when I need to go there. Commands and error text go in code blocks.
