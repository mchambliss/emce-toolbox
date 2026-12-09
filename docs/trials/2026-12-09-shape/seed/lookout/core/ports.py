from dataclasses import dataclass
from typing import Protocol

from lookout.core.model import ProbeSpec


@dataclass(frozen=True)
class ProbeOutcome:
    ok: bool
    latency_ms: float | None
    detail: str


class Prober(Protocol):
    def run(self, spec: ProbeSpec) -> ProbeOutcome: ...


@dataclass(frozen=True)
class Message:
    subject: str
    body: str
    urgent: bool = False


class NotifyError(Exception):
    pass


class Notifier(Protocol):
    name: str

    def send(self, message: Message) -> None: ...
