import json
import logging
import threading
from collections.abc import Callable
from datetime import datetime
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from zoneinfo import ZoneInfo

from lookout.core.model import Snapshot
from lookout.web.status_page import render

log = logging.getLogger(__name__)


class StatusServer:
    def __init__(self, snapshot_source: Callable[[], Snapshot], zone: ZoneInfo, host: str, port: int):
        self._httpd = ThreadingHTTPServer((host, port), _handler(snapshot_source, zone))
        self._thread = threading.Thread(target=self._httpd.serve_forever, name="web", daemon=True)

    @property
    def port(self) -> int:
        return self._httpd.server_address[1]

    def start(self) -> None:
        self._thread.start()

    def stop(self) -> None:
        self._httpd.shutdown()
        self._httpd.server_close()


def snapshot_json(snapshot: Snapshot) -> dict:
    return {
        "taken_at": snapshot.taken_at.isoformat(),
        "services": [
            {
                "name": view.name,
                "status": view.status.value,
                "since": _iso(view.since),
                "last_checked": _iso(view.last_checked),
                "last_detail": view.last_detail,
                "latency_ms": view.latency_ms,
                "uptime_day": view.uptime_day,
                "uptime_week": view.uptime_week,
                "behind": view.behind,
            }
            for view in snapshot.services
        ],
        "recent": [
            {"service": t.service, "old": t.old.value, "new": t.new.value, "at": t.at.isoformat()}
            for t in snapshot.recent
        ],
    }


def _iso(at: datetime | None) -> str | None:
    return at.isoformat() if at else None


def _handler(snapshot_source: Callable[[], Snapshot], zone: ZoneInfo) -> type[BaseHTTPRequestHandler]:
    class Handler(BaseHTTPRequestHandler):
        server_version = "lookout"

        def do_GET(self) -> None:
            snapshot = snapshot_source()
            if self.path in ("/", "/index.html"):
                self._send(200, "text/html; charset=utf-8", render(snapshot, zone).encode())
            elif self.path == "/api/status":
                self._send(200, "application/json", json.dumps(snapshot_json(snapshot)).encode())
            else:
                self._send(404, "text/plain; charset=utf-8", b"not found\n")

        def _send(self, code: int, content_type: str, body: bytes) -> None:
            self.send_response(code)
            self.send_header("Content-Type", content_type)
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, format: str, *args) -> None:
            log.debug("%s %s", self.address_string(), format % args)

    return Handler
