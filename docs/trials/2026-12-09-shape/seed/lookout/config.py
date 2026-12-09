import tomllib
from dataclasses import dataclass
from datetime import timedelta
from pathlib import Path
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from lookout.core.model import ProbeSpec, Service


class ConfigError(Exception):
    pass


@dataclass(frozen=True)
class EmailSettings:
    host: str
    port: int
    username: str
    password_env: str
    sender: str
    recipients: tuple[str, ...]


@dataclass(frozen=True)
class WebhookSettings:
    url: str


@dataclass(frozen=True)
class Config:
    timezone: ZoneInfo
    state_file: Path
    web_host: str
    web_port: int
    email: EmailSettings | None
    webhook: WebhookSettings | None
    services: tuple[Service, ...]


_UNITS = {"s": 1, "m": 60, "h": 3600}


def parse_interval(text: str) -> timedelta:
    number, unit = text[:-1], text[-1:]
    if unit not in _UNITS or not number.isdigit() or int(number) == 0:
        raise ConfigError(f"bad interval {text!r}: use a whole number followed by s, m or h")
    return timedelta(seconds=int(number) * _UNITS[unit])


def load(path: Path) -> Config:
    try:
        raw = tomllib.loads(path.read_text())
    except (OSError, tomllib.TOMLDecodeError) as error:
        raise ConfigError(f"{path}: {error}") from error
    return parse(raw, base=path.parent)


def parse(raw: dict, base: Path = Path(".")) -> Config:
    try:
        zone = ZoneInfo(raw.get("timezone", "UTC"))
    except (ZoneInfoNotFoundError, ValueError) as error:
        raise ConfigError(f"unknown timezone {raw.get('timezone')!r}") from error
    services = tuple(_service(entry) for entry in raw.get("service", []))
    if not services:
        raise ConfigError("no [[service]] entries")
    _check_names(services)
    web = raw.get("web", {})
    notify = raw.get("notify", {})
    return Config(
        timezone=zone,
        state_file=base / raw.get("state_file", "lookout-state.json"),
        web_host=web.get("host", "127.0.0.1"),
        web_port=int(web.get("port", 8321)),
        email=_email(notify["email"]) if "email" in notify else None,
        webhook=WebhookSettings(url=notify["webhook"]["url"]) if "webhook" in notify else None,
        services=services,
    )


def _service(entry: dict) -> Service:
    name = entry.get("name")
    if not name:
        raise ConfigError("a [[service]] has no name")
    kind = entry.get("probe")
    if kind not in ("http", "tcp"):
        raise ConfigError(f"{name}: probe must be http or tcp")
    target = entry.get("target", "")
    if kind == "tcp" and not target.rpartition(":")[2].isdigit():
        raise ConfigError(f"{name}: a tcp target is host:port")
    failures = int(entry.get("failures_before_down", 2))
    if failures < 1:
        raise ConfigError(f"{name}: failures_before_down must be at least 1")
    return Service(
        name=name,
        probe=ProbeSpec(
            kind=kind,
            target=target,
            expect_status=int(entry.get("expect_status", 200)),
            timeout=float(entry.get("timeout", 5.0)),
        ),
        interval=parse_interval(entry.get("interval", "1m")),
        failures_before_down=failures,
        tags=tuple(entry.get("tags", ())),
        depends_on=entry.get("depends_on"),
    )


def _check_names(services: tuple[Service, ...]) -> None:
    names = [service.name for service in services]
    duplicates = sorted({name for name in names if names.count(name) > 1})
    if duplicates:
        raise ConfigError(f"duplicate service names: {', '.join(duplicates)}")
    for service in services:
        if service.depends_on is not None and service.depends_on not in names:
            raise ConfigError(f"{service.name}: depends_on names unknown service {service.depends_on!r}")
        if service.depends_on == service.name:
            raise ConfigError(f"{service.name}: a service can't depend on itself")


def _email(entry: dict) -> EmailSettings:
    try:
        return EmailSettings(
            host=entry["host"],
            port=int(entry.get("port", 587)),
            username=entry["username"],
            password_env=entry["password_env"],
            sender=entry["from"],
            recipients=tuple(entry["to"]),
        )
    except KeyError as error:
        raise ConfigError(f"[notify.email] is missing {error.args[0]}") from error
