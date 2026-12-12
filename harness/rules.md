## Subagents

Start every subagent fresh, with `fork_turns: "none"`, and pass no model. Unless
a step says otherwise, pass `reasoning_effort` `"medium"` for routine work,
`"high"` for judgment work, and `"xhigh"` to the plugin's reviewer. Never `max`,
`ultra` or `persistent`. To start the plugin's builder or reviewer, begin its
message with `Read <its file> and follow it.`, then give the prompt the step
names.

Nothing wakes you when a subagent or a background command ends. While you need
one, wait for subagents with `wait_agent`, poll commands with `write_stdin`, and
don't end your turn.

## Parallel sessions

Planning a spec for parallel sessions is the brainstorm skill's work. The steps
for parallel sessions are only for running an approved spec.
