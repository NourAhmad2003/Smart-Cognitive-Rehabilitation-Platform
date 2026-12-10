import hashlib
from datetime import datetime

from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from app.db import get_db
from app.models import Patient, PatientAccount, PatientSession

bearer = HTTPBearer(auto_error=False)


def current_patient_account(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer),
    db: Session = Depends(get_db),
) -> PatientAccount:
    if not credentials or credentials.scheme.lower() != "bearer":
        raise HTTPException(401, "سجلي الدخول للمتابعة")
    token_hash = hashlib.sha256(credentials.credentials.encode()).hexdigest()
    session = db.query(PatientSession).filter_by(token_hash=token_hash).first()
    if not session or session.expires_at <= datetime.utcnow():
        raise HTTPException(401, "انتهت صلاحية الجلسة؛ سجلي الدخول مجددًا")
    account = db.get(PatientAccount, session.account_id)
    if not account or not account.email_verified:
        raise HTTPException(401, "الحساب غير مؤكد")
    if not db.get(Patient, account.patient_id):
        raise HTTPException(401, "ملف المريض غير متاح")
    return account
