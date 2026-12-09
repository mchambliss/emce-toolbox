from datetime import datetime, timedelta, timezone

from lookout.core.model import ProbeSpec, Service
from lookout.core.ports import Message, NotifyError, ProbeOutcome

START = datetime(2026, 3, 2, 12, 0, tzinfo=timezone.utc)


class FakeClock:
    def __init__(self, start: datetime = START):
        self._now = start

    def now(self) -> datetime:
        return self._now

    def advance(self, **delta: float) -> datetime:
        self._now += timedelta(**delta)
        return self._now


class FakeProber:
    def __init__(self):
        self._answers: dict[str, list[bool]] = {}
        self.calls: list[str] = []

    def script(self, target: str, *answers: bool) -> None:
        self._answers[target] = list(answers)

    def run(self, spec: ProbeSpec) -> ProbeOutcome:
        self.calls.append(spec.target)
        answers = self._answers.get(spec.target, [True])
        ok = answers.pop(0) if len(answers) > 1 else answers[0]
        if ok:
            return ProbeOutcome(ok=True, latency_ms=12.0, detail="connected")
        return ProbeOutcome(ok=False, latency_ms=None, detail="connection refused")


class RecordingNotifier:
    def __init__(self, name: str = "recording"):
        self.name = name
        self.sent: list[Message] = []
        self.failures_left = 0

    def send(self, message: Message) -> None:
        if self.failures_left:
            self.failures_left -= 1
            raise NotifyError("simulated failure")
        self.sent.append(message)

    @property
    def subjects(self) -> list[str]:
        return [message.subject for message in self.sent]


def service(
    name: str,
    *,
    interval: timedelta = timedelta(minutes=1),
    failures_before_down: int = 1,
    tags: tuple[str, ...] = (),
    depends_on: str | None = None,
) -> Service:
    return Service(
        name=name,
        probe=ProbeSpec(kind="tcp", target=name),
        interval=interval,
        failures_before_down=failures_before_down,
        tags=tags,
        depends_on=depends_on,
    )
