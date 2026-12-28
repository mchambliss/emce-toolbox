---
name: foundations
description: Use to set up or improve automated tests, a test runner or CI.
---

# Make a project easy to check

Agents must be able to check their own work here, with the same commands that CI
runs.

**First, which way to go:**

- **A small request that the project already answers** is fast lane. Do the parts of
  "The first group" that it touches.
- **Anything else gets a spec.** Load the `emce-toolbox:brainstorm` skill, unless
  you came from it. Survey and propose while you write the spec, and build nothing
  before it is approved.

The project answers which tool to use when it already uses one, or when its language
comes with one. Any other choice of test framework, runner or CI service is open, and
the owner's to make.

## Survey and propose

1. **Read what exists:** the languages and their versions, the tests and their
   framework, any task runner, the CI configuration, and the commands documented for
   agents.
2. **Choose the kinds of test it needs,** in proportion to the project: unit,
   integration, end-to-end, smoke or agent-run. Few projects need them all. In an
   agent-run check, an agent uses it as a person would. That needs a documented way
   to start it locally with sample data.
3. **Propose the tools.** Each one's current version, and that it works with the
   project's versions, is an outside fact to check.

## The first group

These are the first tasks in the outline, so that later ones can use the commands.
Write each with its exact commands and files, and what passing and failing look like.
A builder has only the spec.

1. **Commands.** One runs the full check. Others run one file, one test, or the tests
   that match a name. Use the language's own runner where it's enough. Add a task
   runner only when it saves real work, such as running several tools in order.
   Set a per-test timeout, so that a hung test fails in minutes, however long the
   suite runs. Where a command can go 15 minutes without output, say for
   how long in its row of the table below.
2. **Output that an agent can use:**
   - a non-zero exit code on any failure;
   - failures first, and short;
   - little or nothing on success;
   - no watch mode and no prompts by default;
   - a machine-readable report, where the tool has one.
3. **CI** calls those commands and has no copies of its own, so the two can't drift.
   The cheapest checks run first. On a failure it keeps the logs, and anything else
   that shows what went wrong.
4. **Prove that the checks can fail.** Break a test on purpose. Confirm that the
   command exits non-zero and points at that test, then restore it. Seeing CI fail
   needs a push, so that half is a hand check for the owner in the closing report, or
   in your last message when there is none.
5. **Document the commands** in a table in the file where the project keeps its
   instructions for agents:

   | To | Run |
   |---|---|
   | Run the full check | `<command>` |
   | Run one test file | `<command> <file>` |
   | Run the tests that match a name | `<command> <name>` |
   | Start it with sample data, if an agent will use it | `<command>` |

Leave out coverage targets, deployment and releases, unless the owner asks.
