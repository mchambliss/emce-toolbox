from datetime import datetime, timezone
from html import escape
from string import Template
from zoneinfo import ZoneInfo

from lookout.core.model import ServiceView, Snapshot, Status, Transition

_PAGE = Template("""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta http-equiv="refresh" content="30">
<title>Lookout</title>
<style>
  body { font: 15px/1.4 system-ui, sans-serif; margin: 2rem auto; max-width: 58rem; color: #1d1d1f; }
  h1 { font-size: 1.4rem; margin-bottom: .2rem; }
  h2 { font-size: 1.1rem; margin-top: 2rem; }
  .summary { color: #555; margin-bottom: 1.5rem; }
  table { border-collapse: collapse; width: 100%; }
  th, td { text-align: left; padding: .45rem .6rem; border-bottom: 1px solid #e5e5e5; }
  th { font-weight: 600; color: #555; font-size: .85rem; }
  .badge { display: inline-block; min-width: 4.5rem; text-align: center; border-radius: 4px;
           padding: .1rem .4rem; color: #fff; font-size: .8rem; }
  .up { background: #2e7d32; }
  .down { background: #c62828; }
  .unknown { background: #757575; }
  .note { color: #777; font-size: .85rem; }
  ol.recent { padding-left: 1.2rem; color: #333; }
</style>
</head>
<body>
<h1>Lookout</h1>
<p class="summary">$summary</p>
<table>
<tr><th>Service</th><th>Status</th><th>Since</th><th>Last check</th><th>Latency</th><th>24h</th><th>7d</th></tr>
$rows
</table>
<h2>Recent changes</h2>
$recent
</body>
</html>
""")


def render(snapshot: Snapshot, zone: ZoneInfo) -> str:
    return _PAGE.substitute(
        summary=_summary(snapshot),
        rows="\n".join(_row(view, zone) for view in snapshot.services),
        recent=_recent(snapshot.recent, zone),
    )


def _summary(snapshot: Snapshot) -> str:
    parts = [f"{snapshot.count(Status.UP)} up", f"{snapshot.count(Status.DOWN)} down"]
    unknown = snapshot.count(Status.UNKNOWN)
    if unknown:
        parts.append(f"{unknown} not checked yet")
    return ", ".join(parts)


def _row(view: ServiceView, zone: ZoneInfo) -> str:
    note = f' <span class="note">behind {escape(view.behind)}</span>' if view.behind else ""
    checked = "never"
    if view.last_checked is not None:
        checked = f"{_ago(view.last_checked)} &middot; {escape(view.last_detail)}"
    return (
        "<tr>"
        f"<td>{escape(view.name)}</td>"
        f'<td><span class="badge {view.status.value}">{view.status.value}</span>{note}</td>'
        f"<td>{_local(view.since, zone)}</td>"
        f"<td>{checked}</td>"
        f"<td>{_latency(view.latency_ms)}</td>"
        f"<td>{_percent(view.uptime_day)}</td>"
        f"<td>{_percent(view.uptime_week)}</td>"
        "</tr>"
    )


def _recent(transitions: tuple[Transition, ...], zone: ZoneInfo) -> str:
    if not transitions:
        return '<p class="note">No changes since Lookout started.</p>'
    items = "\n".join(
        f"<li>{_local(t.at, zone)} &middot; {escape(t.service)}: {t.old.value} &rarr; {t.new.value}</li>"
        for t in transitions
    )
    return f'<ol class="recent">\n{items}\n</ol>'


def _local(at: datetime | None, zone: ZoneInfo) -> str:
    return "&mdash;" if at is None else at.astimezone(zone).strftime("%a %d %b %H:%M")


def _ago(at: datetime) -> str:
    seconds = int((datetime.now(timezone.utc) - at).total_seconds())
    if seconds < 60:
        return f"{seconds}s ago"
    if seconds < 3600:
        return f"{seconds // 60}m ago"
    return f"{seconds // 3600}h ago"


def _latency(ms: float | None) -> str:
    return "&mdash;" if ms is None else f"{ms:.0f} ms"


def _percent(ratio: float | None) -> str:
    return "&mdash;" if ratio is None else f"{ratio * 100:.2f}%"
