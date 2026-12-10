import smtplib
from email.message import EmailMessage

from app.core.config import settings


def email_is_configured() -> bool:
    return all((settings.email_smtp_host, settings.email_smtp_user,
                settings.email_smtp_password, settings.email_from))


def send_security_code(recipient: str, code: str, purpose: str) -> bool:
    if not email_is_configured():
        if settings.email_dev_mode:
            # Development-only fallback. The app surfaces this code in its verification dialog.
            return False
        raise RuntimeError("إعداد البريد الإلكتروني غير مكتمل في backend/.env")
    subject = "رمز التحقق لمنصة التأهيل المعرفي"
    action = "تأكيد البريد الإلكتروني" if purpose == "verify_email" else "إعادة تعيين كلمة المرور"
    message = EmailMessage()
    message["Subject"] = subject
    message["From"] = settings.email_from
    message["To"] = recipient
    message.set_content(
        f"رمز {action} هو: {code}\n\n"
        "ينتهي الرمز خلال 10 دقائق، ولا تشاركه مع أي شخص. "
        "إذا لم تطلب هذا الرمز، يمكنك تجاهل الرسالة."
    )
    smtp_type = smtplib.SMTP_SSL if settings.email_smtp_port == 465 else smtplib.SMTP
    with smtp_type(settings.email_smtp_host, settings.email_smtp_port, timeout=15) as smtp:
        if settings.email_use_tls and settings.email_smtp_port != 465:
            smtp.starttls()
        smtp.login(settings.email_smtp_user, settings.email_smtp_password)
        smtp.send_message(message)
    return True
