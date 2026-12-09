import socket
import time
import urllib.error
import urllib.request

from lookout.core.model import ProbeSpec
from lookout.core.ports import ProbeOutcome


class ProbeFailed(Exception):
    pass


class NetworkProber:
    def run(self, spec: ProbeSpec) -> ProbeOutcome:
        started = time.monotonic()
        try:
            detail = _PROBES[spec.kind](spec)
        except ProbeFailed as failure:
            return ProbeOutcome(ok=False, latency_ms=None, detail=str(failure))
        return ProbeOutcome(ok=True, latency_ms=(time.monotonic() - started) * 1000, detail=detail)


def _http(spec: ProbeSpec) -> str:
    request = urllib.request.Request(spec.target, headers={"User-Agent": "lookout"})
    try:
        with urllib.request.urlopen(request, timeout=spec.timeout) as response:
            status = response.status
    except urllib.error.HTTPError as error:
        status = error.code
    except (urllib.error.URLError, OSError) as error:
        raise ProbeFailed(_reason(error)) from error
    if status != spec.expect_status:
        raise ProbeFailed(f"HTTP {status}, expected {spec.expect_status}")
    return f"HTTP {status}"


def _tcp(spec: ProbeSpec) -> str:
    host, _, port = spec.target.rpartition(":")
    try:
        with socket.create_connection((host, int(port)), timeout=spec.timeout):
            pass
    except OSError as error:
        raise ProbeFailed(_reason(error)) from error
    return "connected"


def _reason(error: Exception) -> str:
    reason = getattr(error, "reason", None) or error
    return str(reason) or type(error).__name__


_PROBES = {"http": _http, "tcp": _tcp}
