import json
import os
import tempfile
from dataclasses import dataclass, field
from datetime import datetime
from pathlib import Path

from lookout.core.model import Status

FORMAT_VERSION = 1


class StateError(Exception):
    pass


@dataclass
class SavedService:
    status: Status
    since: datetime | None
    alerted: bool


@dataclass
class SavedOutboxItem:
    notifier: str
    subject: str
    body: str
    urgent: bool
    attempts: int
    next_attempt: datetime


@dataclass
class SavedState:
    services: dict[str, SavedService] = field(default_factory=dict)
    outbox: list[SavedOutboxItem] = field(default_factory=list)


class StateStore:
    def __init__(self, path: Path):
        self._path = path

    def load(self) -> SavedState:
        try:
            raw = json.loads(self._path.read_text())
        except FileNotFoundError:
            return SavedState()
        except (OSError, json.JSONDecodeError) as error:
            raise StateError(f"{self._path}: {error}") from error
        if raw.get("version") != FORMAT_VERSION:
            raise StateError(f"{self._path}: unsupported state version {raw.get('version')!r}")
        try:
            return SavedState(
                services={name: _service_from(entry) for name, entry in raw["services"].items()},
                outbox=[_outbox_from(entry) for entry in raw["outbox"]],
            )
        except (KeyError, TypeError, ValueError) as error:
            raise StateError(f"{self._path}: malformed state: {error}") from error

    def save(self, state: SavedState) -> None:
        raw = {
            "version": FORMAT_VERSION,
            "services": {name: _service_to(saved) for name, saved in state.services.items()},
            "outbox": [_outbox_to(item) for item in state.outbox],
        }
        self._path.parent.mkdir(parents=True, exist_ok=True)
        handle, temporary = tempfile.mkstemp(dir=self._path.parent, prefix=".lookout-", suffix=".json")
        try:
            with os.fdopen(handle, "w") as file:
                json.dump(raw, file, indent=2)
                file.flush()
                os.fsync(file.fileno())
            os.replace(temporary, self._path)
        finally:
            Path(temporary).unlink(missing_ok=True)


def _time_to(value: datetime | None) -> str | None:
    return value.isoformat() if value else None


def _time_from(value: str | None) -> datetime | None:
    return datetime.fromisoformat(value) if value else None


def _service_to(saved: SavedService) -> dict:
    return {"status": saved.status.value, "since": _time_to(saved.since), "alerted": saved.alerted}


def _service_from(entry: dict) -> SavedService:
    return SavedService(
        status=Status(entry["status"]),
        since=_time_from(entry["since"]),
        alerted=bool(entry["alerted"]),
    )


def _outbox_to(item: SavedOutboxItem) -> dict:
    return {
        "notifier": item.notifier,
        "subject": item.subject,
        "body": item.body,
        "urgent": item.urgent,
        "attempts": item.attempts,
        "next_attempt": item.next_attempt.isoformat(),
    }


def _outbox_from(entry: dict) -> SavedOutboxItem:
    return SavedOutboxItem(
        notifier=entry["notifier"],
        subject=entry["subject"],
        body=entry["body"],
        urgent=bool(entry["urgent"]),
        attempts=int(entry["attempts"]),
        next_attempt=datetime.fromisoformat(entry["next_attempt"]),
    )
