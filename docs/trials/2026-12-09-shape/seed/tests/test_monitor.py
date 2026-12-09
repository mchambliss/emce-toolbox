import tempfile
import unittest
from datetime import timedelta
from pathlib import Path

from lookout.core.model import Status
from lookout.core.monitor import Monitor
from lookout.core.state import StateStore
from tests.support import START, FakeClock, FakeProber, RecordingNotifier, service


class MonitorTest(unittest.TestCase):
    def setUp(self):
        self.clock = FakeClock()
        self.prober = FakeProber()
        self.notifier = RecordingNotifier()

    def monitor(self, *services, store=None):
        return Monitor(list(services), self.prober, [self.notifier], self.clock, store)

    def test_first_successful_check_sends_nothing(self):
        monitor = self.monitor(service("nas"))
        monitor.tick()
        self.assertEqual(self.notifier.sent, [])
        self.assertEqual(monitor.snapshot().services[0].status, Status.UP)

    def test_one_failure_is_not_an_outage_when_two_are_needed(self):
        self.prober.script("nas", True, False, True)
        monitor = self.monitor(service("nas", failures_before_down=2))
        monitor.tick()
        self.clock.advance(minutes=1)
        monitor.tick()
        self.clock.advance(seconds=15)
        monitor.tick()
        self.assertEqual(self.notifier.sent, [])

    def test_unconfirmed_failure_is_rechecked_after_fifteen_seconds(self):
        self.prober.script("nas", True, False, False)
        monitor = self.monitor(service("nas", failures_before_down=2))
        monitor.tick()
        self.clock.advance(minutes=1)
        monitor.tick()
        self.clock.advance(seconds=15)
        monitor.tick()
        self.assertEqual(self.notifier.subjects, ["DOWN: nas"])

    def test_recovery_says_how_long_it_was_down(self):
        self.prober.script("nas", True, False, False, True)
        monitor = self.monitor(service("nas"))
        monitor.tick()
        self.clock.advance(minutes=1)
        monitor.tick()
        self.clock.advance(minutes=1)
        monitor.tick()
        self.clock.advance(minutes=1, seconds=30)
        monitor.tick()
        self.assertEqual(self.notifier.subjects, ["DOWN: nas", "RECOVERED: nas"])
        self.assertIn("after 2m", self.notifier.sent[1].body)

    def test_down_alert_for_a_critical_service_is_urgent(self):
        self.prober.script("router", False)
        monitor = self.monitor(service("router", tags=("critical",)))
        monitor.tick()
        self.assertTrue(self.notifier.sent[0].urgent)

    def test_failed_send_is_retried_after_thirty_seconds(self):
        self.prober.script("nas", False)
        self.notifier.failures_left = 1
        monitor = self.monitor(service("nas", interval=timedelta(hours=1)))
        monitor.tick()
        self.clock.advance(seconds=29)
        monitor.tick()
        self.assertEqual(self.notifier.sent, [])
        self.clock.advance(seconds=1)
        monitor.tick()
        self.assertEqual(self.notifier.subjects, ["DOWN: nas"])

    def test_gives_up_after_five_failed_sends(self):
        self.prober.script("nas", False)
        self.notifier.failures_left = 5
        monitor = self.monitor(service("nas", interval=timedelta(hours=1)))
        for _ in range(6):
            monitor.tick()
            self.clock.advance(minutes=10)
        self.assertEqual(self.notifier.sent, [])
        self.assertEqual(monitor.next_wake(), START + timedelta(hours=1))

    def test_restart_does_not_repeat_a_sent_alert(self):
        self.prober.script("nas", False)
        with tempfile.TemporaryDirectory() as folder:
            store = StateStore(Path(folder) / "state.json")
            self.monitor(service("nas"), store=store).tick()
            self.clock.advance(minutes=5)
            self.monitor(service("nas"), store=store).tick()
        self.assertEqual(self.notifier.subjects, ["DOWN: nas"])

    def test_restart_still_announces_recovery(self):
        self.prober.script("nas", False, True)
        with tempfile.TemporaryDirectory() as folder:
            store = StateStore(Path(folder) / "state.json")
            self.monitor(service("nas"), store=store).tick()
            self.clock.advance(minutes=5)
            self.monitor(service("nas"), store=store).tick()
        self.assertEqual(self.notifier.subjects, ["DOWN: nas", "RECOVERED: nas"])

    def test_service_behind_a_down_parent_does_not_alert(self):
        self.prober.script("router", False)
        self.prober.script("nas", False)
        monitor = self.monitor(service("router"), service("nas", depends_on="router"))
        monitor.tick()
        self.assertEqual(self.notifier.subjects, ["DOWN: router"])
        self.assertEqual(monitor.snapshot().services[1].behind, "router")

    def test_child_still_down_after_parent_recovers_alerts_then(self):
        self.prober.script("router", False, True)
        self.prober.script("nas", False)
        monitor = self.monitor(service("router"), service("nas", depends_on="router"))
        monitor.tick()
        self.clock.advance(minutes=1)
        monitor.tick()
        self.assertEqual(self.notifier.subjects, ["DOWN: router", "RECOVERED: router", "DOWN: nas"])
        self.assertIn("router is back up, but nas is still down", self.notifier.sent[2].body)

    def test_uptime_counts_failed_checks_in_the_last_day(self):
        self.prober.script("nas", True, True, True, False)
        monitor = self.monitor(service("nas", interval=timedelta(hours=1), failures_before_down=5))
        for _ in range(4):
            monitor.tick()
            self.clock.advance(hours=1)
        monitor.tick()
        self.assertAlmostEqual(monitor.snapshot().services[0].uptime_day, 3 / 5)

    def test_reload_keeps_the_state_of_unchanged_services(self):
        self.prober.script("nas", False)
        monitor = self.monitor(service("nas"))
        monitor.tick()
        monitor.request_reload([service("nas"), service("plex")])
        self.clock.advance(minutes=1)
        monitor.tick()
        self.assertEqual(self.notifier.subjects, ["DOWN: nas"])
        self.assertEqual([view.name for view in monitor.snapshot().services], ["nas", "plex"])

    def test_next_wake_is_the_earliest_check(self):
        monitor = self.monitor(service("nas", interval=timedelta(minutes=5)), service("dns"))
        monitor.tick()
        self.assertEqual(monitor.next_wake(), START + timedelta(minutes=1))


if __name__ == "__main__":
    unittest.main()
