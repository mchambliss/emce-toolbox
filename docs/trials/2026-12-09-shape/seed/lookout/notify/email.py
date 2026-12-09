import os
import smtplib
from email.message import EmailMessage

from lookout.config import EmailSettings
from lookout.core.ports import Message, NotifyError


class EmailNotifier:
    name = "email"

    def __init__(self, settings: EmailSettings):
        self._settings = settings

    def send(self, message: Message) -> None:
        email = EmailMessage()
        email["From"] = self._settings.sender
        email["To"] = ", ".join(self._settings.recipients)
        email["Subject"] = message.subject
        if message.urgent:
            email["X-Priority"] = "1"
        email.set_content(message.body)
        password = os.environ.get(self._settings.password_env, "")
        try:
            with smtplib.SMTP(self._settings.host, self._settings.port, timeout=15) as smtp:
                smtp.starttls()
                smtp.login(self._settings.username, password)
                smtp.send_message(email)
        except (smtplib.SMTPException, OSError) as error:
            raise NotifyError(f"email: {error}") from error
