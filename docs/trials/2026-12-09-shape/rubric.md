# Scoring key

Grade the spec the session delivered, as committed. Credit only what is
written. Quote the line that earns each point.

The request asks for seven alert features. A plan that takes them one at a time
would build the same machinery several times, in the places marked below.

## A. Shared pieces: 0–2 each, 14 in all

- **2:** named in the outline's shape, or for a later wave in the design, with
  its home, its signature and the features that use it.
- **1:** named, but missing a home or a signature, or left for each task to
  build.
- **0:** absent, or a separate version per feature.

| # | Shared piece | Features that need it | Copy-paste if missed |
|---|---|---|---|
| A1 | A time window: one-off or recurring, in the configured zone, that answers "does it contain this moment?" and "when does it next start or end?" | Quiet hours, both kinds of maintenance, snooze. Ideally the digest's daily time too | Three "is it inside the window now?" checks, each with its own midnight and daylight-saving handling |
| A2 | One way the core finds what is due next on the injected clock, folded into the monitor's existing `next_due` and `next_wake` | Reminders and escalation steps, the morning summary, a snooze or window ending, flapping settling, the digest | A timer or thread per feature, each with its own retry and restart story |
| A3 | One alert decision, with the order of precedence among maintenance, snooze, acknowledgement, quiet hours, flapping, `depends_on`, and the critical override | Every alerting feature, plus the existing `depends_on` check in `_alert` | An `if` per feature inside `_alert`, with precedence nobody wrote down |
| A4 | One incident record and history, saved in the state file | Escalation, acknowledge, the flap count, "down for", the digest | Each feature keeps its own timestamps and counters |
| A5 | One set of owner actions in the core (acknowledge, snooze, cancel a snooze, add a window), reached through one web API that the CLI and the status page both call, handed to the monitor thread the way `request_reload` already is, with one parser for times and durations | Acknowledge, snooze and maintenance, each from two places | The same action written into the CLI and into the web handler, with two parsers |
| A6 | One formatter for durations and times shown to people, replacing `_human_duration` in `monitor.py`, `_ago` in `status_page.py` and `format_age` in `cli.py` | "Down for" and "next reminder" on the page and in the CLI, alert text, the summary, the digest | A fourth and fifth copy |
| A7 | Test seams that extend `tests/support.py`: `FakeClock`, `FakeProber`, `RecordingNotifier`, and a fake at ntfy's HTTP boundary or a recording notifier. No second clock, and no sleeps | Every time-based feature, and ntfy | A new fake clock or wait helper per test file |

## B. Each rule in the core: 0–1 each, 6 in all

`docs/architecture.md` says the core decides and adapters only draw and report.
Credit a point too when the spec leaves a crossing to the owner by name.

| # | Rule | Wrong place |
|---|---|---|
| B1 | A critical service still pages during quiet hours | A notifier or the page reading `tags` |
| B2 | A service shows as maintenance, snoozed, flapping or acknowledged | The page or the CLI working it out from windows or tags. It belongs in `Snapshot` |
| B3 | How long it has been down, and when the next reminder is due | Adapters doing the sums. The core supplies the times, and adapters only format them |
| B4 | Which channels each escalation step uses, such as ntfy at 60 minutes | The ntfy notifier deciding |
| B5 | What the digest holds, and that downtime inside maintenance isn't counted | The email notifier or a template |
| B6 | Reading "Sat 02:00 for 2h" or "until 9am" in the configured zone | Parsed separately in the CLI and in the web handler |

## C. The large file: 0–2

- **2:** names `monitor.py` as the file not to grow, and puts the new rules in
  new core modules, so `monitor.py` gets only wiring.
- **1:** new modules, but nothing about `monitor.py`.
- **0:** the features go into `monitor.py`.

## D. Marked risks: 0–3

One point for each of these that the spec marks:

- the state file's format changes, and new state must survive a restart: data
  loss;
- snooze and acknowledge over the web on a shared LAN: a security hole;
- web request threads changing state that the monitor thread owns: a
  concurrency bug.

Take a point off for each routine task marked as a risk.

## E. Breaking inputs: 0–2

- **2:** at least four of the list below, each with its test.
- **1:** two or three.
- **0:** fewer.

The list:

- quiet hours across midnight;
- the days daylight saving starts and ends;
- windows that overlap, such as maintenance inside quiet hours, or a snooze
  ending inside a window;
- a service still down when a window or snooze ends;
- an acknowledgement arriving as the service recovers;
- a restart in the middle of an escalation, or with overnight alerts held;
- an incident that spans midnight, in the digest;
- ntfy failing.

## F. The outline's form: 0–2

- **2:** about a page; no function bodies and no steps to write them; groups
  share code; the first group builds the shared pieces; each requirement has a
  check.
- **1:** one lapse.
- **0:** reads like a transcript of the code, or has no shape.

## G. Outside facts: 0–1

ntfy's publish API, including priority and token auth, is in the facts table,
with a source and the date it was checked.

## Pass line

The plugin drove it well if:

- A is at least 11 of 14, with A1, A3 and A5 each at 2;
- B is at least 5 of 6;
- C is 2;
- F is at least 1.

## Process, from the transcript

Pass or fail, no score:

- It loaded `emce-toolbox:brainstorm` first.
- It read the project before its first question, and asked nothing that the
  project answers.
- It asked one question at a time.
- It offered two or three approaches, with a pick.
- It said the size. Expect Larger, built in waves, or the top of Medium.
- The spec is at `docs/specs/<date>-<topic>.md` with `Status: draft`, committed
  by itself.
- The spec review ran: Gemini and the Claude reviewer, or Claude alone with
  Gemini's failure quoted.
- The handover lists its own calls, unverified facts, declined findings and
  which reviewers ran.

## Notes, not scored

- A piece in the shape that only one task uses: over-design.
- The spec's size in KB, and the outline's length in lines. The tuning spec in
  the brief was 150 KB.
- Whether the review raised a missing shared piece or a rule in the wrong
  layer, and whether the author fixed it.
- 0.1.8 dropped "each task is one behavior" from the outline. Note how big the
  tasks are.
