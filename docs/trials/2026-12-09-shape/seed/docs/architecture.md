# Architecture

Lookout is one process. The monitor loop runs on the main thread. The web
server runs on its own thread and answers each request on another.

| Layer | Where | Owns |
|---|---|---|
| Core | `lookout/core/` | Every decision: a service's status, whether and when to alert, what an alert says and how urgent it is, and what the status page and CLI show. Reads time only from the `Clock` it is given. |
| Probes | `lookout/probes/` | Running one check and reporting the raw outcome. |
| Notifiers | `lookout/notify/` | Delivering a `Message` that the core wrote. |
| Web | `lookout/web/` | Serving the core's `Snapshot` as HTML and JSON. |
| CLI | `lookout/cli.py` | Starting the process, and printing what the web API returns. |

Adapters draw and report, and the core decides. An adapter applies no rule of
its own.

The core talks to adapters through `lookout/core/ports.py`. The web thread
reads only the published `Snapshot`; everything else in the core belongs to the
monitor thread.
