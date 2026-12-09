import json
import unittest
import urllib.request
from datetime import timedelta
from zoneinfo import ZoneInfo

from lookout.core.model import ServiceView, Snapshot, Status, Transition
from lookout.web.server import StatusServer
from lookout.web.status_page import render
from tests.support import START

DENVER = ZoneInfo("America/Denver")


def view(name="nas", status=Status.UP, **fields):
    defaults = dict(
        since=START,
        last_checked=START,
        last_detail="connected",
        latency_ms=12.0,
        uptime_day=1.0,
        uptime_week=0.99,
    )
    return ServiceView(name=name, status=status, **{**defaults, **fields})


class StatusPageTest(unittest.TestCase):
    def test_summary_counts_services_by_status(self):
        snapshot = Snapshot(START, (view("nas"), view("plex", Status.DOWN), view("dns")), ())
        self.assertIn("2 up, 1 down", render(snapshot, DENVER))

    def test_since_is_shown_in_the_configured_zone(self):
        html = render(Snapshot(START, (view(),), ()), DENVER)
        self.assertIn("Mon 02 Mar 05:00", html)

    def test_service_names_are_escaped(self):
        html = render(Snapshot(START, (view("<script>"),), ()), DENVER)
        self.assertNotIn("<script>", html)

    def test_shows_which_parent_a_service_is_behind(self):
        html = render(Snapshot(START, (view("nas", Status.DOWN, behind="router"),), ()), DENVER)
        self.assertIn("behind router", html)

    def test_lists_recent_changes(self):
        change = Transition("nas", Status.UP, Status.DOWN, START + timedelta(minutes=3))
        html = render(Snapshot(START, (view(),), (change,)), DENVER)
        self.assertIn("nas: up &rarr; down", html)


class StatusServerTest(unittest.TestCase):
    def test_api_returns_the_current_snapshot(self):
        snapshot = Snapshot(START, (view("nas", Status.DOWN),), ())
        server = StatusServer(lambda: snapshot, DENVER, "127.0.0.1", 0)
        server.start()
        try:
            with urllib.request.urlopen(f"http://127.0.0.1:{server.port}/api/status", timeout=5) as response:
                data = json.load(response)
        finally:
            server.stop()
        self.assertEqual(data["services"][0]["status"], "down")
        self.assertEqual(data["services"][0]["since"], "2026-03-02T12:00:00+00:00")


if __name__ == "__main__":
    unittest.main()
