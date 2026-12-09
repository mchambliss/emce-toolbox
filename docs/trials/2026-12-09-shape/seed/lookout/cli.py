import argparse
import json
import logging
import signal
import sys
import threading
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

from lookout import config as config_module
from lookout.config import Config
from lookout.core.clock import SystemClock
from lookout.core.monitor import Monitor
from lookout.core.state import StateError, StateStore
from lookout.notify.email import EmailNotifier
from lookout.notify.webhook import WebhookNotifier
from lookout.probes.network import NetworkProber
from lookout.web.server import StatusServer


def main(argv: list[str] | None = None) -> None:
    parser = argparse.ArgumentParser(prog="lookout", description="Self-hosted uptime monitor.")
    parser.add_argument("--config", type=Path, default=Path("lookout.toml"))
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("run", help="probe services, send alerts and serve the status page")
    commands.add_parser("status", help="print each service's status from the running monitor")
    check = commands.add_parser("check", help="probe one service now and print the outcome")
    check.add_argument("service")
    args = parser.parse_args(argv)
    try:
        config = config_module.load(args.config)
    except config_module.ConfigError as error:
        sys.exit(f"lookout: {error}")
    command = {"run": _run, "status": _status, "check": _check}[args.command]
    sys.exit(command(config, args))


def _run(config: Config, args: argparse.Namespace) -> int:
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")
    notifiers = []
    if config.email is not None:
        notifiers.append(EmailNotifier(config.email))
    if config.webhook is not None:
        notifiers.append(WebhookNotifier(config.webhook))
    try:
        monitor = Monitor(
            list(config.services), NetworkProber(), notifiers, SystemClock(), StateStore(config.state_file)
        )
    except StateError as error:
        print(f"lookout: {error}", file=sys.stderr)
        return 1
    server = StatusServer(monitor.snapshot, config.timezone, config.web_host, config.web_port)
    stop = threading.Event()
    signal.signal(signal.SIGTERM, lambda *_: stop.set())
    signal.signal(signal.SIGINT, lambda *_: stop.set())
    signal.signal(signal.SIGHUP, lambda *_: _reload(args.config, monitor))
    server.start()
    logging.info("status page on http://%s:%d/", config.web_host, server.port)
    try:
        monitor.run(stop)
    finally:
        server.stop()
    return 0


def _reload(path: Path, monitor: Monitor) -> None:
    try:
        monitor.request_reload(list(config_module.load(path).services))
    except config_module.ConfigError as error:
        logging.error("reload failed, keeping the old services: %s", error)


def _status(config: Config, args: argparse.Namespace) -> int:
    host = "127.0.0.1" if config.web_host in ("", "0.0.0.0") else config.web_host
    url = f"http://{host}:{config.web_port}/api/status"
    try:
        with urllib.request.urlopen(url, timeout=5) as response:
            data = json.load(response)
    except (urllib.error.URLError, OSError) as error:
        print(f"lookout: can't reach {url}. Is `lookout run` going? ({error})", file=sys.stderr)
        return 1
    print(format_status(data, datetime.now(timezone.utc)))
    return 2 if any(service["status"] == "down" for service in data["services"]) else 0


def format_status(data: dict, now: datetime) -> str:
    rows = [("SERVICE", "STATUS", "FOR", "CHECKED")]
    for service in data["services"]:
        status = service["status"]
        if service["behind"]:
            status += f" (behind {service['behind']})"
        rows.append(
            (
                service["name"],
                status,
                format_age(service["since"], now),
                format_age(service["last_checked"], now, suffix=" ago"),
            )
        )
    widths = [max(len(row[column]) for row in rows) for column in range(len(rows[0]))]
    return "\n".join(
        "  ".join(cell.ljust(width) for cell, width in zip(row, widths)).rstrip() for row in rows
    )


def format_age(iso: str | None, now: datetime, suffix: str = "") -> str:
    if not iso:
        return "-"
    seconds = int((now - datetime.fromisoformat(iso)).total_seconds())
    if seconds < 90:
        return f"{seconds}s{suffix}"
    if seconds < 90 * 60:
        return f"{round(seconds / 60)}m{suffix}"
    if seconds < 48 * 3600:
        return f"{round(seconds / 3600)}h{suffix}"
    return f"{round(seconds / 86400)}d{suffix}"


def _check(config: Config, args: argparse.Namespace) -> int:
    service = next((s for s in config.services if s.name == args.service), None)
    if service is None:
        print(f"lookout: no service named {args.service!r}", file=sys.stderr)
        return 1
    outcome = NetworkProber().run(service.probe)
    latency = f" in {outcome.latency_ms:.0f} ms" if outcome.latency_ms is not None else ""
    print(f"{service.name}: {'up' if outcome.ok else 'down'}{latency} ({outcome.detail})")
    return 0 if outcome.ok else 2
