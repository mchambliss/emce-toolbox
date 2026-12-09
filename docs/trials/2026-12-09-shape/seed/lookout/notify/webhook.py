import json
import urllib.error
import urllib.request

from lookout.config import WebhookSettings
from lookout.core.ports import Message, NotifyError


class WebhookNotifier:
    name = "webhook"

    def __init__(self, settings: WebhookSettings):
        self._url = settings.url

    def send(self, message: Message) -> None:
        payload = {"subject": message.subject, "body": message.body, "urgent": message.urgent}
        request = urllib.request.Request(
            self._url,
            data=json.dumps(payload).encode(),
            method="POST",
            headers={"Content-Type": "application/json"},
        )
        try:
            with urllib.request.urlopen(request, timeout=10):
                pass
        except (urllib.error.URLError, OSError) as error:
            raise NotifyError(f"webhook: {error}") from error
