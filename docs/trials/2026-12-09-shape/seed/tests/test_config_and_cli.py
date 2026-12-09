import unittest
from datetime import timedelta
from pathlib import Path

from lookout import config
from lookout.cli import format_status
from tests.support import START

ROOT = Path(__file__).resolve().parent.parent


def raw(*services, **top):
    return {"timezone": "America/Denver", **top, "service": list(services)}


def tcp(name, **fields):
    return {"name": name, "probe": "tcp", "target": f"{name}.lan:80", **fields}


class ConfigTest(unittest.TestCase):
    def test_example_config_loads(self):
        loaded = config.load(ROOT / "lookout.toml")
        self.assertEqual(loaded.services[0].name, "router")
        self.assertEqual(loaded.services[0].interval, timedelta(seconds=30))

    def test_duplicate_names_are_refused(self):
        with self.assertRaises(config.ConfigError):
            config.parse(raw(tcp("nas"), tcp("nas")))

    def test_dependency_on_an_unknown_service_is_refused(self):
        with self.assertRaises(config.ConfigError):
            config.parse(raw(tcp("nas", depends_on="switch")))

    def test_interval_needs_a_unit(self):
        with self.assertRaises(config.ConfigError):
            config.parse(raw(tcp("nas", interval="30")))

    def test_unknown_timezone_is_refused(self):
        with self.assertRaises(config.ConfigError):
            config.parse(raw(tcp("nas"), timezone="Mars/Olympus"))


class StatusTableTest(unittest.TestCase):
    def test_table_shows_how_long_each_service_has_been_in_its_state(self):
        data = {
            "services": [
                {"name": "nas", "status": "down", "since": "2026-03-02T10:00:00+00:00",
                 "last_checked": "2026-03-02T11:59:30+00:00", "behind": None},
                {"name": "plex", "status": "down", "since": "2026-03-02T11:58:00+00:00",
                 "last_checked": None, "behind": "nas"},
            ]
        }
        self.assertEqual(
            format_status(data, START),
            "SERVICE  STATUS             FOR  CHECKED\n"
            "nas      down               2h   30s ago\n"
            "plex     down (behind nas)  2m   -",
        )


if __name__ == "__main__":
    unittest.main()
