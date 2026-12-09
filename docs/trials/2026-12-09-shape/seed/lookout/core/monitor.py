import logging
import threading
from collections import deque
from dataclasses import dataclass, field
from datetime import datetime, timedelta

from lookout.core.clock import Clock
from lookout.core.model import CheckResult, Service, ServiceView, Snapshot, Status, Transition
from lookout.core.ports import Message, Notifier, NotifyError, ProbeOutcome, Prober
from lookout.core.state import SavedOutboxItem, SavedService, SavedState, StateStore

log = logging.getLogger(__name__)

CRITICAL_TAG = "critical"
CONFIRM_INTERVAL = timedelta(seconds=15)
HISTORY_LIMIT = 200
RECENT_LIMIT = 20
MAX_SEND_ATTEMPTS = 5
FIRST_RETRY_DELAY = timedelta(seconds=30)
MAX_RETRY_DELAY = timedelta(minutes=10)
LONGEST_WAIT = timedelta(seconds=30)
UPTIME_BUCKET = timedelta(hours=1)
UPTIME_BUCKETS_KEPT = 24 * 7


@dataclass
class _UptimeBucket:
    start: datetime
    checks: int = 0
    failures: int = 0


@dataclass
class _Runtime:
    service: Service
    status: Status = Status.UNKNOWN
    since: datetime | None = None
    failures: int = 0
    alerted: bool = False
    behind: str | None = None
    last: CheckResult | None = None
    next_due: datetime | None = None
    buckets: deque = field(default_factory=lambda: deque(maxlen=UPTIME_BUCKETS_KEPT))

    def record(self, result: CheckResult) -> None:
        start = _bucket_start(result.at)
        if not self.buckets or self.buckets[-1].start != start:
            self.buckets.append(_UptimeBucket(start))
        bucket = self.buckets[-1]
        bucket.checks += 1
        if not result.ok:
            bucket.failures += 1

    def uptime(self, now: datetime, window: timedelta) -> float | None:
        recent = [bucket for bucket in self.buckets if bucket.start >= now - window]
        checks = sum(bucket.checks for bucket in recent)
        if checks == 0:
            return None
        return 1 - sum(bucket.failures for bucket in recent) / checks


@dataclass
class _Pending:
    notifier: str
    message: Message
    attempts: int
    next_attempt: datetime


class Monitor:
    def __init__(
        self,
        services: list[Service],
        prober: Prober,
        notifiers: list[Notifier],
        clock: Clock,
        store: StateStore | None = None,
    ):
        self._prober = prober
        self._clock = clock
        self._store = store
        self._notifiers = {notifier.name: notifier for notifier in notifiers}
        self._runtimes = {service.name: _Runtime(service) for service in services}
        self._outbox: list[_Pending] = []
        self._history: deque[Transition] = deque(maxlen=HISTORY_LIMIT)
        self._lock = threading.Lock()
        self._pending_reload: list[Service] | None = None
        self._snapshot = Snapshot(taken_at=clock.now(), services=(), recent=())
        self._restore()
        self._publish(clock.now())

    def tick(self) -> list[Transition]:
        now = self._clock.now()
        self._apply_reload()
        transitions = []
        for runtime in self._runtimes.values():
            if runtime.next_due is None or runtime.next_due <= now:
                transition = self._check(runtime, now)
                if transition is not None:
                    transitions.append(transition)
        for transition in transitions:
            self._history.append(transition)
            self._alert(self._runtimes[transition.service], transition)
        for transition in transitions:
            if transition.new is Status.UP:
                self._release_children(transition.service, now)
        sent = self._flush_outbox(now)
        if transitions or sent:
            self._save()
        self._publish(now)
        return transitions

    def next_wake(self) -> datetime:
        now = self._clock.now()
        due = [runtime.next_due or now for runtime in self._runtimes.values()]
        due += [item.next_attempt for item in self._outbox]
        return min(due, default=now + LONGEST_WAIT)

    def run(self, stop: threading.Event) -> None:
        while not stop.is_set():
            self.tick()
            wait = self.next_wake() - self._clock.now()
            stop.wait(min(max(wait, timedelta(0)), LONGEST_WAIT).total_seconds())

    def snapshot(self) -> Snapshot:
        with self._lock:
            return self._snapshot

    def request_reload(self, services: list[Service]) -> None:
        with self._lock:
            self._pending_reload = list(services)

    def _apply_reload(self) -> None:
        with self._lock:
            services, self._pending_reload = self._pending_reload, None
        if services is None:
            return
        old = self._runtimes
        self._runtimes = {}
        for service in services:
            runtime = old.get(service.name)
            if runtime is None or runtime.service.probe != service.probe:
                runtime = _Runtime(service)
            else:
                runtime.service = service
            self._runtimes[service.name] = runtime
        removed = sorted(set(old) - set(self._runtimes))
        log.info("reloaded %d services; removed: %s", len(self._runtimes), ", ".join(removed) or "none")

    def _check(self, runtime: _Runtime, now: datetime) -> Transition | None:
        try:
            outcome = self._prober.run(runtime.service.probe)
        except Exception as error:
            log.exception("probe for %s raised", runtime.service.name)
            outcome = ProbeOutcome(ok=False, latency_ms=None, detail=f"probe error: {error}")
        result = CheckResult(ok=outcome.ok, at=now, latency_ms=outcome.latency_ms, detail=outcome.detail)
        runtime.last = result
        runtime.record(result)
        runtime.next_due = now + runtime.service.interval
        if result.ok:
            runtime.failures = 0
            return self._move(runtime, Status.UP, result)
        runtime.failures += 1
        if runtime.failures >= runtime.service.failures_before_down:
            return self._move(runtime, Status.DOWN, result)
        runtime.next_due = now + min(runtime.service.interval, CONFIRM_INTERVAL)
        return None

    def _move(self, runtime: _Runtime, new: Status, result: CheckResult) -> Transition | None:
        if runtime.status is new:
            return None
        transition = Transition(
            service=runtime.service.name,
            old=runtime.status,
            new=new,
            at=result.at,
            was_since=runtime.since,
            detail=result.detail,
        )
        runtime.status = new
        runtime.since = result.at
        return transition

    def _alert(self, runtime: _Runtime, transition: Transition) -> None:
        if transition.new is Status.DOWN:
            runtime.behind = self._down_parent(runtime.service)
            if runtime.behind is not None:
                log.info("%s is down behind %s; not alerting", runtime.service.name, runtime.behind)
                return
            runtime.alerted = True
            self._queue(_down_message(runtime.service, transition), transition.at)
        elif transition.new is Status.UP:
            runtime.behind = None
            if runtime.alerted:
                runtime.alerted = False
                self._queue(_recovery_message(runtime.service, transition), transition.at)

    def _down_parent(self, service: Service) -> str | None:
        seen = {service.name}
        parent = service.depends_on
        while parent is not None and parent not in seen:
            runtime = self._runtimes.get(parent)
            if runtime is None:
                return None
            if runtime.status is Status.DOWN:
                return parent
            seen.add(parent)
            parent = runtime.service.depends_on
        return None

    def _release_children(self, parent: str, now: datetime) -> None:
        for runtime in self._runtimes.values():
            if runtime.behind != parent or runtime.status is not Status.DOWN:
                continue
            runtime.behind = self._down_parent(runtime.service)
            if runtime.behind is None and not runtime.alerted:
                runtime.alerted = True
                self._queue(_still_down_message(runtime.service, runtime.since, parent, now), now)

    def _queue(self, message: Message, at: datetime) -> None:
        for name in self._notifiers:
            self._outbox.append(_Pending(name, message, attempts=0, next_attempt=at))

    def _flush_outbox(self, now: datetime) -> bool:
        changed = False
        remaining = []
        for item in self._outbox:
            if item.next_attempt > now:
                remaining.append(item)
                continue
            changed = True
            try:
                self._notifiers[item.notifier].send(item.message)
            except NotifyError as error:
                item.attempts += 1
                if item.attempts >= MAX_SEND_ATTEMPTS:
                    log.error("gave up on %r via %s: %s", item.message.subject, item.notifier, error)
                    continue
                item.next_attempt = now + _retry_delay(item.attempts)
                log.warning("send via %s failed, retrying at %s: %s", item.notifier, item.next_attempt, error)
                remaining.append(item)
        self._outbox = remaining
        return changed

    def _publish(self, now: datetime) -> None:
        views = tuple(_view(runtime, now) for runtime in self._runtimes.values())
        recent = tuple(reversed(self._history))[:RECENT_LIMIT]
        with self._lock:
            self._snapshot = Snapshot(taken_at=now, services=views, recent=recent)

    def _restore(self) -> None:
        if self._store is None:
            return
        saved = self._store.load()
        for name, entry in saved.services.items():
            runtime = self._runtimes.get(name)
            if runtime is not None:
                runtime.status, runtime.since, runtime.alerted = entry.status, entry.since, entry.alerted
        self._outbox = [
            _Pending(item.notifier, Message(item.subject, item.body, item.urgent), item.attempts, item.next_attempt)
            for item in saved.outbox
            if item.notifier in self._notifiers
        ]

    def _save(self) -> None:
        if self._store is None:
            return
        state = SavedState(
            services={
                name: SavedService(runtime.status, runtime.since, runtime.alerted)
                for name, runtime in self._runtimes.items()
            },
            outbox=[
                SavedOutboxItem(
                    notifier=item.notifier,
                    subject=item.message.subject,
                    body=item.message.body,
                    urgent=item.message.urgent,
                    attempts=item.attempts,
                    next_attempt=item.next_attempt,
                )
                for item in self._outbox
            ],
        )
        try:
            self._store.save(state)
        except OSError as error:
            log.error("could not save state: %s", error)


def _view(runtime: _Runtime, now: datetime) -> ServiceView:
    last = runtime.last
    return ServiceView(
        name=runtime.service.name,
        status=runtime.status,
        since=runtime.since,
        last_checked=last.at if last else None,
        last_detail=last.detail if last else "",
        latency_ms=last.latency_ms if last else None,
        uptime_day=runtime.uptime(now, timedelta(days=1)),
        uptime_week=runtime.uptime(now, timedelta(days=7)),
        behind=runtime.behind,
    )


def _down_message(service: Service, transition: Transition) -> Message:
    body = "\n".join(
        [
            f"{service.name} has been down since {transition.at:%Y-%m-%d %H:%M} UTC.",
            f"Last check: {transition.detail or 'no detail'}",
            f"Target: {service.probe.target}",
        ]
    )
    return Message(subject=f"DOWN: {service.name}", body=body, urgent=CRITICAL_TAG in service.tags)


def _still_down_message(service: Service, since: datetime | None, parent: str, now: datetime) -> Message:
    took = f" It has been down for {_human_duration(now - since)}." if since else ""
    body = f"{parent} is back up, but {service.name} is still down.{took}\nTarget: {service.probe.target}"
    return Message(subject=f"DOWN: {service.name}", body=body, urgent=CRITICAL_TAG in service.tags)


def _recovery_message(service: Service, transition: Transition) -> Message:
    after = ""
    if transition.was_since is not None:
        after = f" after {_human_duration(transition.at - transition.was_since)}"
    return Message(subject=f"RECOVERED: {service.name}", body=f"{service.name} is back up{after}.")


def _human_duration(delta: timedelta) -> str:
    seconds = int(delta.total_seconds())
    if seconds < 60:
        return f"{seconds}s"
    minutes = seconds // 60
    if minutes < 60:
        return f"{minutes}m"
    hours, minutes = divmod(minutes, 60)
    if hours < 24:
        return f"{hours}h {minutes}m"
    days, hours = divmod(hours, 24)
    return f"{days}d {hours}h"


def _retry_delay(attempts: int) -> timedelta:
    return min(FIRST_RETRY_DELAY * 2 ** (attempts - 1), MAX_RETRY_DELAY)


def _bucket_start(at: datetime) -> datetime:
    return at.replace(minute=0, second=0, microsecond=0)
