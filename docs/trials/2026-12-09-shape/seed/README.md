# Lookout

A small self-hosted uptime monitor for a home lab. It probes services over HTTP
or TCP, sends an email and a webhook when one goes down or comes back, and
serves a status page on the local network.

Python 3.12 or later, standard library only.

```bash
python3 -m lookout run              # probe, alert and serve the status page
python3 -m lookout status           # print each service's status
python3 -m lookout check nas        # probe one service now
kill -HUP <pid>                     # reload lookout.toml
```

The configuration is `lookout.toml`. Each `[[service]]` has a name, a probe
(`http` or `tcp`), a target and an interval. `tags = ["critical"]` makes its
alerts urgent. `depends_on` names a service it sits behind: while that one is
down, this one doesn't alert.

What Lookout must remember across a restart is in the state file.
