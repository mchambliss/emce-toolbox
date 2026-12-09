from dataclasses import dataclass
from datetime import datetime, timedelta
from enum import Enum


class Status(Enum):
    UNKNOWN = "unknown"
    UP = "up"
    DOWN = "down"


@dataclass(frozen=True)
class ProbeSpec:
    kind: str
    target: str
    expect_status: int = 200
    timeout: float = 5.0


@dataclass(frozen=True)
class Service:
    name: str
    probe: ProbeSpec
    interval: timedelta
    failures_before_down: int = 2
    tags: tuple[str, ...] = ()
    depends_on: str | None = None


@dataclass(frozen=True)
class CheckResult:
    ok: bool
    at: datetime
    latency_ms: float | None = None
    detail: str = ""


@dataclass(frozen=True)
class Transition:
    service: str
    old: Status
    new: Status
    at: datetime
    was_since: datetime | None = None
    detail: str = ""


@dataclass(frozen=True)
class ServiceView:
    name: str
    status: Status
    since: datetime | None
    last_checked: datetime | None
    last_detail: str
    latency_ms: float | None
    uptime_day: float | None
    uptime_week: float | None
    behind: str | None = None


@dataclass(frozen=True)
class Snapshot:
    taken_at: datetime
    services: tuple[ServiceView, ...]
    recent: tuple[Transition, ...]

    def count(self, status: Status) -> int:
        return sum(1 for view in self.services if view.status is status)
