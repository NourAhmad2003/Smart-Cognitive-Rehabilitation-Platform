import hashlib
import re
import secrets
from datetime import datetime, timedelta

from fastapi import APIRouter, Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from app.api.auth import bearer, current_patient_account
from app.core.config import settings
from app.core.security import hash_password, verify_password
from app.db import get_db
from app.models import Patient, PatientAccount, PatientAuthToken, PatientSession
from app.services.email import email_is_configured, send_security_code

router = APIRouter(prefix="/patient-auth", tags=["Patient accounts"])
CODE_TTL = timedelta(minutes=10)
SESSION_TTL = timedelta(days=30)
EMAIL_RE = re.compile(r"^[^\s@]+@[^\s@]+\.[^\s@]{2,}$")


class RegisterIn(BaseModel):
    patientCode: str = Field(min_length=4, max_length=40)
    email: str = Field(min_length=5, max_length=254)
    password: str = Field(min_length=8, max_length=128)


class EmailCodeIn(BaseModel):
    email: str
    code: str = Field(pattern=r"^\d{6}$")


class EmailOnlyIn(BaseModel):
    email: str = Field(min_length=5, max_length=254)


class ResetPasswordIn(EmailCodeIn):
    newPassword: str = Field(min_length=8, max_length=128)


class LoginIn(BaseModel):
    email: str
    password: str


def _email(value: str) -> str:
    normalized = value.strip().lower()
    if not EMAIL_RE.fullmatch(normalized):
        raise HTTPException(422, "صيغة البريد الإلكتروني غير صحيحة")
    return normalized


def _email_delivery_available() -> bool:
    return email_is_configured() or settings.email_dev_mode


def _issue_code(db: Session, account: PatientAccount, purpose: str) -> str:
    now = datetime.utcnow()
    previous = db.query(PatientAuthToken).filter_by(account_id=account.id, purpose=purpose, used_at=None).all()
    for token in previous:
        token.used_at = now
    code = f"{secrets.randbelow(1_000_000):06d}"
    db.add(PatientAuthToken(
        account_id=account.id,
        purpose=purpose,
        token_hash=hashlib.sha256(code.encode()).hexdigest(),
        expires_at=now + CODE_TTL,
    ))
    db.commit()
    return code


def _check_code(db: Session, account: PatientAccount, purpose: str, code: str) -> PatientAuthToken:
    token = db.query(PatientAuthToken).filter_by(account_id=account.id, purpose=purpose, used_at=None).order_by(PatientAuthToken.created_at.desc()).first()
    if not token or token.expires_at < datetime.utcnow() or token.attempts >= 5:
        raise HTTPException(400, "الرمز غير صالح أو انتهت صلاحيته")
    expected = hashlib.sha256(code.encode()).hexdigest()
    if not secrets.compare_digest(token.token_hash, expected):
        token.attempts += 1
        db.commit()
        raise HTTPException(400, "الرمز غير صالح أو انتهت صلاحيته")
    return token


def _send_code(db: Session, account: PatientAccount, purpose: str) -> str | None:
    if not _email_delivery_available():
        raise HTTPException(503, "خدمة البريد غير مهيأة. أكملي إعداد EMAIL_SMTP في backend/.env")
    now = datetime.utcnow()
    latest = db.query(PatientAuthToken).filter_by(account_id=account.id, purpose=purpose).order_by(PatientAuthToken.created_at.desc()).first()
    if latest and latest.created_at > now - timedelta(seconds=60):
        raise HTTPException(429, "انتظري دقيقة قبل طلب رمز جديد")
    code = _issue_code(db, account, purpose)
    try:
        sent_by_email = send_security_code(account.email, code, purpose)
        return None if sent_by_email else code
    except Exception as error:
        raise HTTPException(503, "تعذر إرسال البريد. راجعي إعدادات SMTP واتصال الخادم") from error


@router.post("/register", status_code=202)
def register(payload: RegisterIn, db: Session = Depends(get_db)):
    email = _email(payload.email)
    patient_code = re.sub(r"[\s.,،؛:]+$", "", payload.patientCode.strip()).upper()
    patient = db.query(Patient).filter_by(patient_code=patient_code).first()
    if not patient:
        raise HTTPException(404, "رمز المريض غير معروف؛ راجعي الرمز في بوابة المعالج")
    if settings.email_verification_required and not _email_delivery_available():
        raise HTTPException(503, "خدمة البريد غير مهيأة. أكملي إعداد EMAIL_SMTP في backend/.env")
    account = db.query(PatientAccount).filter_by(email=email).first()
    linked_account = db.query(PatientAccount).filter_by(patient_id=patient.id).first()
    if account and account.email_verified:
        raise HTTPException(409, "يوجد حساب مسجل بهذا البريد")
    if linked_account and linked_account.id != (account.id if account else None):
        raise HTTPException(409, "رمز المريض مرتبط بحساب آخر")
    if account:
        account.patient_id = patient.id
        account.password_hash = hash_password(payload.password)
        account.email_verified = not settings.email_verification_required
    else:
        account = PatientAccount(patient_id=patient.id, email=email, password_hash=hash_password(payload.password), email_verified=not settings.email_verification_required)
        db.add(account)
        db.flush()
    db.commit()
    db.refresh(account)
    if not settings.email_verification_required:
        return {"message": "تم إنشاء الحساب. يمكنك تسجيل الدخول الآن.", "emailVerified": True}
    development_code = _send_code(db, account, "verify_email")
    response = {"message": "أرسلنا رمز تأكيد إلى البريد الإلكتروني" if development_code is None else "وضع التطوير المحلي: استخدمي رمز التأكيد الظاهر داخل التطبيق.", "emailVerified": False}
    if development_code is not None:
        response["developmentCode"] = development_code
    return response


@router.post("/verify-email")
def verify_email(payload: EmailCodeIn, db: Session = Depends(get_db)):
    account = db.query(PatientAccount).filter_by(email=_email(payload.email)).first()
    if not account:
        raise HTTPException(400, "تعذر تأكيد البريد أو انتهت صلاحية الرمز")
    token = _check_code(db, account, "verify_email", payload.code)
    token.used_at = datetime.utcnow()
    account.email_verified = True
    db.commit()
    return {"verified": True}


@router.post("/resend-verification", status_code=202)
def resend_verification(payload: EmailOnlyIn, db: Session = Depends(get_db)):
    if not settings.email_verification_required:
        return {"message": "تأكيد البريد الإلكتروني متوقف حالياً في النسخة المحلية."}
    if not _email_delivery_available():
        raise HTTPException(503, "خدمة البريد غير مهيأة. أكملي إعداد EMAIL_SMTP في backend/.env")
    account = db.query(PatientAccount).filter_by(email=_email(payload.email)).first()
    if account and not account.email_verified:
        development_code = _send_code(db, account, "verify_email")
        if development_code is not None:
            return {"message": "وضع التطوير المحلي: استخدمي رمز التأكيد الظاهر داخل التطبيق.", "developmentCode": development_code}
    return {"message": "إذا كان الحساب بانتظار التأكيد، فسيصل رمز جديد إلى بريده"}


@router.post("/login")
def login(payload: LoginIn, db: Session = Depends(get_db)):
    account = db.query(PatientAccount).filter_by(email=_email(payload.email)).first()
    if not account or not verify_password(payload.password, account.password_hash):
        raise HTTPException(401, "البريد أو كلمة المرور غير صحيحة")
    if not account.email_verified and settings.email_verification_required:
        raise HTTPException(403, "أكدي بريدك الإلكتروني قبل تسجيل الدخول")
    if not account.email_verified:
        account.email_verified = True
        db.commit()
    patient = db.get(Patient, account.patient_id)
    if not patient:
        raise HTTPException(401, "ملف المريض المرتبط بالحساب غير متاح")
    raw_token = secrets.token_urlsafe(32)
    db.add(PatientSession(account_id=account.id, token_hash=hashlib.sha256(raw_token.encode()).hexdigest(), expires_at=datetime.utcnow() + SESSION_TTL))
    db.commit()
    return {"accessToken": raw_token, "patientCode": patient.patient_code, "email": account.email}


@router.post("/password-reset/request", status_code=202)
def request_password_reset(payload: EmailOnlyIn, db: Session = Depends(get_db)):
    if not _email_delivery_available():
        raise HTTPException(503, "خدمة البريد غير مهيأة. أكملي إعداد EMAIL_SMTP في backend/.env")
    email = _email(payload.email)
    account = db.query(PatientAccount).filter_by(email=email, email_verified=True).first()
    if account:
        development_code = _send_code(db, account, "reset_password")
        if development_code is not None:
            return {"message": "وضع التطوير المحلي: رمز استعادة كلمة المرور ظاهر داخل التطبيق.", "developmentCode": development_code}
    return {"message": "إذا كان البريد مرتبطًا بحساب مؤكد، فسيصلك رمز لاستعادة كلمة المرور"}


@router.post("/password-reset/confirm")
def reset_password(payload: ResetPasswordIn, db: Session = Depends(get_db)):
    account = db.query(PatientAccount).filter_by(email=_email(payload.email), email_verified=True).first()
    if not account:
        raise HTTPException(400, "الرمز غير صالح أو انتهت صلاحيته")
    token = _check_code(db, account, "reset_password", payload.code)
    token.used_at = datetime.utcnow()
    account.password_hash = hash_password(payload.newPassword)
    db.query(PatientSession).filter_by(account_id=account.id).delete()
    db.commit()
    return {"reset": True}


@router.post("/logout")
def logout(
    credentials: HTTPAuthorizationCredentials = Depends(bearer),
    account: PatientAccount = Depends(current_patient_account),
    db: Session = Depends(get_db),
):
    token_hash = hashlib.sha256(credentials.credentials.encode()).hexdigest()
    db.query(PatientSession).filter_by(account_id=account.id, token_hash=token_hash).delete()
    db.commit()
    return {"ok": True}
