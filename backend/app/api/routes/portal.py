from datetime import datetime, date, time, timezone
from typing import Optional
from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session
from sqlalchemy import func, or_
from app.db import get_db
from app.api.auth import current_patient_account
from app.models import Assessment, Exercise, ExerciseResult, Notification, Patient, PatientAccount, PatientAuthToken, PatientSession, PlanExercise, RehabSession, TherapistSettings, TreatmentPlan
from app.core.domains import CORE_DOMAINS

router = APIRouter(prefix='/therapist', tags=['Therapist portal'])
TRAINING_LEVELS = {1: 'مبتدئ', 2: 'متوسط', 3: 'متقدم'}
TRAINING_LEVEL_CODES = {label: code for code, label in TRAINING_LEVELS.items()}

def utc_iso(value: datetime) -> str:
    if value.tzinfo is None:
        value = value.replace(tzinfo=timezone.utc)
    return value.astimezone(timezone.utc).isoformat().replace('+00:00', 'Z')

def patient_out(p, db):
    latest = db.query(Assessment).filter_by(patient_id=p.id, status='مكتمل').order_by(Assessment.assessed_at.desc()).first()
    last = db.query(RehabSession).filter_by(patient_id=p.id).filter(RehabSession.status == 'مكتملة').order_by(RehabSession.scheduled_at.desc()).first()
    account = db.query(PatientAccount).filter_by(patient_id=p.id, email_verified=True).first()
    return {'id':p.id,'patientCode':p.patient_code,'name':p.name,'email':account.email if account else '', 'age':p.age,'phone':p.phone,'gender':p.gender,'strokeDate':p.stroke_date,'affectedSide':p.affected_side,'emergencyContact':p.emergency_contact,'address':p.address,'condition':p.condition,'diagnosis':p.diagnosis,'level':p.level,'status':p.status,'assessmentStatus':p.assessment_status,'baselineScores':p.baseline_scores or {},'assignedDomains':p.assigned_domains or [],'clinicianPlanNote':p.clinician_plan_note,'progress':round(latest.score or 0) if latest else 0,'lastSession':last.scheduled_at.isoformat() if last else None,'createdAt':p.created_at.isoformat()}
def exercise_out(x):
    return {'id':x.id,'slug':x.slug,'title':x.title,'domain':x.domain,'level':x.level,'durationMinutes':x.duration_minutes,'description':x.description,'isActive':x.is_active,'completionRate':x.completion_rate}

class PatientCreate(BaseModel):
    name: str = Field(min_length=2, max_length=160)
    age: Optional[int] = Field(default=None, ge=1, le=120)
    condition: str = 'تأهيل معرفي'
    diagnosis: str = 'احتياج لبرنامج تأهيل معرفي'
    level: str = 'مبتدئ'
    status: str = 'مستقر'
    assignedDomains: list[str] = Field(default_factory=list)
class SessionCreate(BaseModel):
    patientId: int
    exerciseId: Optional[int] = None
    type: str
    scheduledAt: datetime
    durationMinutes: int = Field(default=30, ge=1, le=240)
class AssessmentCreate(BaseModel):
    patientId: int
    type: str
    domains: list[str]
    assessedAt: datetime = Field(default_factory=datetime.utcnow)
    durationMinutes: int = 0
    score: Optional[float] = Field(default=None, ge=0, le=100)
    domainScores: dict[str, float] = Field(default_factory=dict)
    status: str = 'مجدول'
class ResultIn(BaseModel):
    resultKey: str = Field(min_length=4, max_length=100)
    patientCode: str
    exerciseSlug: str
    domain: str
    level: int = Field(ge=1, le=20)
    score: float = Field(ge=0, le=100)
    durationSeconds: float = Field(gt=0)
    responseTimeMs: Optional[float] = None
    completedAt: datetime = Field(default_factory=datetime.utcnow)

class InitialAssessmentIn(BaseModel):
    patientCode: str
    domainScores: dict[str, float]
    durationMinutes: int = Field(default=0, ge=0, le=240)
    assessedAt: datetime = Field(default_factory=datetime.utcnow)

class PatientAppLookup(BaseModel):
    patientCode: str

class ContactRequestIn(BaseModel):
    patientCode: str
    kind: str = Field(default='طلب تواصل', min_length=2, max_length=80)
    message: str = Field(min_length=3, max_length=1000)

class PatientProfileUpdate(BaseModel):
    fullName: Optional[str] = Field(default=None, min_length=2, max_length=160)
    age: Optional[int] = Field(default=None, ge=1, le=120)
    phone: Optional[str] = Field(default=None, max_length=40)
    gender: Optional[str] = Field(default=None, max_length=20)
    strokeDate: Optional[str] = Field(default=None, max_length=20)
    diagnosis: Optional[str] = Field(default=None, max_length=240)
    affectedSide: Optional[str] = Field(default=None, max_length=40)
    emergencyContact: Optional[str] = Field(default=None, max_length=180)
    address: Optional[str] = Field(default=None, max_length=240)

@router.get('/domains')
def domains(): return CORE_DOMAINS

@router.get('/patient-app/{patient_code}/home')
def patient_app_home(patient_code: str, db: Session = Depends(get_db), account: PatientAccount = Depends(current_patient_account)):
    patient = db.get(Patient, account.patient_id)
    if not patient or patient.patient_code != patient_code.strip().upper(): raise HTTPException(403, 'هذا الملف غير مرتبط بالحساب الحالي')
    plan = db.query(TreatmentPlan).filter_by(patient_id=patient.id, is_active=True).first()
    assigned = []
    if plan:
        assigned = [exercise_out(row) for row in db.query(Exercise).join(PlanExercise, PlanExercise.exercise_id == Exercise.id).filter(PlanExercise.plan_id == plan.id, Exercise.is_active == True).all()]
    assessments = db.query(Assessment).filter_by(patient_id=patient.id).order_by(Assessment.assessed_at.desc()).limit(20).all()
    results = db.query(ExerciseResult).filter_by(patient_id=patient.id).order_by(ExerciseResult.completed_at.desc()).limit(100).all()
    scheduled_sessions = db.query(RehabSession).filter_by(patient_id=patient.id).order_by(RehabSession.scheduled_at.desc()).limit(100).all()
    therapist_settings = db.get(TherapistSettings, 1)
    doctor_name = (therapist_settings.profile or {}).get('name', '') if therapist_settings else ''
    return {
        'patient': {'id':patient.id,'patientCode':patient.patient_code,'name':patient.name,'email':account.email,'age':patient.age,'phone':patient.phone,'gender':patient.gender,'strokeDate':patient.stroke_date,'affectedSide':patient.affected_side,'emergencyContact':patient.emergency_contact,'address':patient.address,'condition':patient.condition,'diagnosis':patient.diagnosis,'doctorName':doctor_name,'level':patient.level,'currentLevel':TRAINING_LEVEL_CODES.get(patient.level, 1),'assessmentStatus':patient.assessment_status,'baselineScores':patient.baseline_scores or {},'assignedDomains':patient.assigned_domains or [],'planNote':patient.clinician_plan_note},
        'plan': None if not plan else {'title':plan.title,'sessionsPerWeek':plan.sessions_per_week,'currentWeek':plan.current_week,'exercises':assigned},
        'sessions':[{'id':s.id,'type':s.type,'scheduledAt':utc_iso(s.scheduled_at),'durationMinutes':s.duration_minutes,'score':s.score,'status':s.status} for s in scheduled_sessions],
        'assessments':[{'id':a.id,'type':a.type,'domains':a.domains or [],'domainScores':a.domain_scores or {},'assessedAt':utc_iso(a.assessed_at),'durationMinutes':a.duration_minutes,'score':a.score,'status':a.status} for a in assessments],
        'results':[{'resultKey':r.result_key,'exerciseSlug':r.exercise_slug,'domain':r.domain,'level':r.level,'score':r.score,'durationSeconds':r.duration_seconds,'responseTimeMs':r.response_time_ms,'completedAt':r.completed_at.isoformat()} for r in results],
    }

@router.post('/patient-app/initial-assessment', status_code=201)
def patient_app_initial_assessment(payload: InitialAssessmentIn, db: Session = Depends(get_db), account: PatientAccount = Depends(current_patient_account)):
    patient = db.get(Patient, account.patient_id)
    if not patient or patient.patient_code != payload.patientCode.strip().upper(): raise HTTPException(403, 'رمز المريض لا يطابق الحساب الحالي')
    allowed = {item['id'] for item in CORE_DOMAINS}
    if not payload.domainScores or any(key not in allowed or value < 0 or value > 100 for key, value in payload.domainScores.items()):
        raise HTTPException(422, 'نتائج المجالات غير صالحة')
    score = sum(payload.domainScores.values()) / len(payload.domainScores)
    assessment = Assessment(patient_id=patient.id,type='التقييم المعرفي الأولي',domains=list(payload.domainScores),domain_scores=payload.domainScores,assessed_at=payload.assessedAt,duration_minutes=payload.durationMinutes,score=score,status='بانتظار المراجعة',source='patient_app')
    patient.baseline_scores = payload.domainScores
    patient.assessment_status = 'pending_review'
    db.add(assessment)
    db.commit()
    db.refresh(assessment)
    return {'assessmentId':assessment.id,'status':patient.assessment_status}

@router.post('/patient-app/contact', status_code=201)
def patient_app_contact(payload: ContactRequestIn, db: Session = Depends(get_db), account: PatientAccount = Depends(current_patient_account)):
    patient = db.get(Patient, account.patient_id)
    if not patient or patient.patient_code != payload.patientCode.strip().upper(): raise HTTPException(403, 'رمز المريض لا يطابق الحساب الحالي')
    item = Notification(patient_id=patient.id, type='therapist', title=f'{payload.kind} — {patient.name}', text=payload.message)
    db.add(item); db.commit(); db.refresh(item)
    return {'ok':True,'requestId':item.id,'message':'تم إرسال الطلب إلى فريق المعالجة'}

@router.put('/patient-app/{patient_code}/profile')
def update_patient_app_profile(patient_code: str, payload: PatientProfileUpdate, db: Session = Depends(get_db), account: PatientAccount = Depends(current_patient_account)):
    patient = db.get(Patient, account.patient_id)
    if not patient or patient.patient_code != patient_code.strip().upper(): raise HTTPException(403, 'هذا الملف غير مرتبط بالحساب الحالي')
    fields = {
        'fullName':'name', 'age':'age', 'phone':'phone', 'gender':'gender',
        'strokeDate':'stroke_date', 'diagnosis':'diagnosis', 'affectedSide':'affected_side',
        'emergencyContact':'emergency_contact', 'address':'address',
    }
    for key, value in payload.model_dump(exclude_unset=True).items():
        if key == 'fullName' and value is not None:
            value = value.strip()
            if not value: raise HTTPException(422, 'الاسم الكامل مطلوب')
        if value is not None or key == 'age': setattr(patient, fields[key], value)
    db.commit(); db.refresh(patient)
    return {'ok':True,'patient':patient_out(patient,db)}

@router.get('/patients')
def patients(q: str = '', status: str = '', db: Session = Depends(get_db)):
    query = db.query(Patient)
    if status: query = query.filter(Patient.status == status)
    if q: query = query.filter((Patient.name.ilike(f'%{q}%')) | (Patient.patient_code.ilike(f'%{q}%')) | (Patient.condition.ilike(f'%{q}%')))
    rows = query.order_by(Patient.id).all()
    return {'items':[patient_out(p,db) for p in rows], 'total':len(rows)}

@router.post('/patients', status_code=201)
def create_patient(payload: PatientCreate, db: Session = Depends(get_db)):
    allowed = {d['id'] for d in CORE_DOMAINS}
    if any(x not in allowed for x in payload.assignedDomains): raise HTTPException(422, 'مجال معرفي غير معروف')
    p = Patient(patient_code=f'P-{datetime.utcnow():%y%m%d%H%M%S%f}', name=payload.name, age=payload.age, condition=payload.condition, diagnosis=payload.diagnosis, level=payload.level, status=payload.status, assigned_domains=payload.assignedDomains or list(allowed))
    db.add(p); db.commit(); db.refresh(p)
    return patient_out(p,db)

@router.get('/patients/{patient_id}')
def patient_detail(patient_id:int, db:Session=Depends(get_db)):
    p=db.get(Patient,patient_id)
    if not p: raise HTTPException(404,'المريض غير موجود')
    plans=db.query(TreatmentPlan).filter_by(patient_id=p.id,is_active=True).all()
    sessions=db.query(RehabSession).filter_by(patient_id=p.id).order_by(RehabSession.scheduled_at.desc()).limit(20).all()
    assessments=db.query(Assessment).filter_by(patient_id=p.id).order_by(Assessment.assessed_at.desc()).limit(20).all()
    plan=plans[0] if plans else None
    assigned=[]
    if plan:
        assigned=[exercise_out(x) for x in db.query(Exercise).join(PlanExercise,PlanExercise.exercise_id==Exercise.id).filter(PlanExercise.plan_id==plan.id).all()]
    return {**patient_out(p,db),'plan':({'title':plan.title,'sessionsPerWeek':plan.sessions_per_week,'currentWeek':plan.current_week,'exercises':assigned} if plan else None),'sessions':[{'id':s.id,'type':s.type,'scheduledAt':utc_iso(s.scheduled_at),'durationMinutes':s.duration_minutes,'score':s.score,'status':s.status} for s in sessions],'assessments':[{'id':a.id,'type':a.type,'domains':a.domains,'domainScores':a.domain_scores,'assessedAt':a.assessed_at.isoformat(),'durationMinutes':a.duration_minutes,'score':a.score,'status':a.status} for a in assessments]}

@router.delete('/patients/{patient_id}', status_code=204)
def delete_patient(patient_id:int, db:Session=Depends(get_db)):
    patient=db.get(Patient,patient_id)
    if not patient: raise HTTPException(404,'المريض غير موجود')
    session_ids=[row[0] for row in db.query(RehabSession.id).filter_by(patient_id=patient_id).all()]
    account_ids=[row[0] for row in db.query(PatientAccount.id).filter_by(patient_id=patient_id).all()]
    plan_ids=[row[0] for row in db.query(TreatmentPlan.id).filter_by(patient_id=patient_id).all()]
    notices=db.query(Notification).filter(Notification.patient_id==patient_id)
    if session_ids: notices=notices.filter(or_(Notification.patient_id==patient_id,Notification.session_id.in_(session_ids)))
    notices.delete(synchronize_session=False)
    if account_ids:
        db.query(PatientAuthToken).filter(PatientAuthToken.account_id.in_(account_ids)).delete(synchronize_session=False)
        db.query(PatientSession).filter(PatientSession.account_id.in_(account_ids)).delete(synchronize_session=False)
    if plan_ids:
        db.query(PlanExercise).filter(PlanExercise.plan_id.in_(plan_ids)).delete(synchronize_session=False)
    db.query(Assessment).filter_by(patient_id=patient_id).delete(synchronize_session=False)
    db.query(ExerciseResult).filter_by(patient_id=patient_id).delete(synchronize_session=False)
    db.query(RehabSession).filter_by(patient_id=patient_id).delete(synchronize_session=False)
    db.query(TreatmentPlan).filter_by(patient_id=patient_id).delete(synchronize_session=False)
    db.query(PatientAccount).filter_by(patient_id=patient_id).delete(synchronize_session=False)
    db.delete(patient)
    db.commit()

@router.get('/exercises')
def exercises(domain:str='', q:str='', db:Session=Depends(get_db)):
    query=db.query(Exercise).filter_by(is_active=True)
    if domain: query=query.filter_by(domain=domain)
    if q: query=query.filter(Exercise.title.ilike(f'%{q}%'))
    rows=query.order_by(Exercise.domain,Exercise.id).all()
    return {'items':[exercise_out(x) for x in rows],'total':len(rows)}

@router.post('/patients/{patient_id}/plan/exercises/{exercise_id}',status_code=201)
def assign_exercise(patient_id:int,exercise_id:int,db:Session=Depends(get_db)):
    if not db.get(Patient,patient_id): raise HTTPException(404,'المريض غير موجود')
    if not db.get(Exercise,exercise_id): raise HTTPException(404,'التمرين غير موجود')
    plan=db.query(TreatmentPlan).filter_by(patient_id=patient_id,is_active=True).first()
    if not plan: plan=TreatmentPlan(patient_id=patient_id); db.add(plan); db.flush()
    exists=db.query(PlanExercise).filter_by(plan_id=plan.id,exercise_id=exercise_id).first()
    if not exists: db.add(PlanExercise(plan_id=plan.id,exercise_id=exercise_id)); db.commit()
    return {'ok':True,'planId':plan.id}

@router.delete('/patients/{patient_id}/plan/exercises/{exercise_id}',status_code=204)
def remove_plan_exercise(patient_id:int,exercise_id:int,db:Session=Depends(get_db)):
    if not db.get(Patient,patient_id): raise HTTPException(404,'المريض غير موجود')
    plan=db.query(TreatmentPlan).filter_by(patient_id=patient_id,is_active=True).first()
    if not plan: raise HTTPException(404,'لا توجد خطة نشطة للمريض')
    link=db.query(PlanExercise).filter_by(plan_id=plan.id,exercise_id=exercise_id).first()
    if not link: raise HTTPException(404,'التمرين غير موجود في خطة المريض')
    db.delete(link); db.commit()


@router.get('/sessions')
def sessions(q:str='',db:Session=Depends(get_db)):
    query=db.query(RehabSession,Patient).join(Patient)
    if q.strip(): query=query.filter((Patient.name.ilike(f'%{q.strip()}%')) | (RehabSession.type.ilike(f'%{q.strip()}%')))
    rows=query.order_by(RehabSession.scheduled_at.desc()).limit(200).all()
    return {'items':[{'id':s.id,'patientId':p.id,'patient':p.name,'patientCode':p.patient_code,'type':s.type,'scheduledAt':utc_iso(s.scheduled_at),'durationMinutes':s.duration_minutes,'score':s.score,'status':s.status} for s,p in rows],'total':len(rows)}
@router.post('/sessions',status_code=201)
def create_session(payload:SessionCreate,db:Session=Depends(get_db)):
    patient=db.get(Patient,payload.patientId)
    if not patient: raise HTTPException(404,'المريض غير موجود')
    s=RehabSession(patient_id=payload.patientId,exercise_id=payload.exerciseId,type=payload.type,scheduled_at=payload.scheduledAt,duration_minutes=payload.durationMinutes,status='مجدولة')
    db.add(s)
    db.add(Notification(patient_id=patient.id,type='session',title='موعد جديد',text=f'{payload.type} — {utc_iso(payload.scheduledAt)}'))
    db.commit(); db.refresh(s)
    return {'id':s.id,'patientId':s.patient_id,'type':s.type,'scheduledAt':utc_iso(s.scheduled_at),'status':s.status}

@router.patch('/sessions/{session_id}/cancel')
def cancel_session(session_id:int,db:Session=Depends(get_db)):
    session=db.get(RehabSession,session_id)
    if not session: raise HTTPException(404,'الجلسة غير موجودة')
    if session.status == 'مكتملة': raise HTTPException(409,'لا يمكن إلغاء جلسة مكتملة')
    session.status='ملغاة'; db.commit()
    return {'ok':True,'status':session.status}

@router.get('/assessments')
def assessments(q:str='',db:Session=Depends(get_db)):
    query=db.query(Assessment,Patient).join(Patient)
    if q.strip(): query=query.filter((Patient.name.ilike(f'%{q.strip()}%')) | (Assessment.type.ilike(f'%{q.strip()}%')))
    rows=query.order_by(Assessment.assessed_at.desc()).limit(200).all()
    return {'items':[{'id':a.id,'patientId':p.id,'patient':p.name,'type':a.type,'domains':a.domains or [],'domainScores':a.domain_scores or {},'assessedAt':a.assessed_at.isoformat(),'durationMinutes':a.duration_minutes,'score':a.score,'status':a.status} for a,p in rows],'total':len(rows)}
@router.post('/assessments',status_code=201)
def create_assessment(payload:AssessmentCreate,db:Session=Depends(get_db)):
    if not db.get(Patient,payload.patientId): raise HTTPException(404,'المريض غير موجود')
    a=Assessment(patient_id=payload.patientId,type=payload.type,domains=payload.domains,domain_scores=payload.domainScores,assessed_at=payload.assessedAt,duration_minutes=payload.durationMinutes,score=payload.score,status=payload.status)
    db.add(a); db.commit(); db.refresh(a); return {'id':a.id,'status':a.status}

class PlanApproval(BaseModel):
    level: int = Field(ge=1, le=3)
    domains: list[str]
    planNote: str = ''

@router.put('/patients/{patient_id}/plan/approve')
def approve_patient_plan(patient_id:int, payload:PlanApproval, db:Session=Depends(get_db)):
    patient=db.get(Patient,patient_id)
    if not patient: raise HTTPException(404,'المريض غير موجود')
    allowed={d['id'] for d in CORE_DOMAINS}
    if not payload.domains or any(d not in allowed for d in payload.domains): raise HTTPException(422,'مجال معرفي غير معروف')
    patient.level=TRAINING_LEVELS[payload.level]
    patient.assigned_domains=payload.domains
    patient.clinician_plan_note=payload.planNote
    patient.assessment_status='reviewed'
    plan=db.query(TreatmentPlan).filter_by(patient_id=patient.id,is_active=True).first()
    if not plan:
        plan=TreatmentPlan(patient_id=patient.id,title=f'خطة التأهيل المعرفي - {patient.name}',sessions_per_week=3,current_week=1,is_active=True)
        db.add(plan)
    pending=db.query(Assessment).filter_by(patient_id=patient.id,source='patient_app',status='بانتظار المراجعة').order_by(Assessment.assessed_at.desc()).first()
    if pending: pending.status='مكتمل'
    db.commit()
    return {'ok':True,'assessmentStatus':patient.assessment_status,'currentLevel':payload.level}

@router.post('/patient-app/results',status_code=201)
def receive_patient_result(payload:ResultIn,db:Session=Depends(get_db),account:PatientAccount=Depends(current_patient_account)):
    existing=db.query(ExerciseResult).filter_by(result_key=payload.resultKey).first()
    if existing: return {'id':existing.id,'duplicate':True}
    patient=db.get(Patient,account.patient_id)
    exercise=db.query(Exercise).filter_by(slug=payload.exerciseSlug).first()
    if not patient or patient.patient_code != payload.patientCode.strip().upper() or not exercise: raise HTTPException(404,'رمز المريض أو التمرين غير معروف')
    if payload.domain != exercise.domain: raise HTTPException(422,'المجال لا يطابق مجال التمرين')
    result=ExerciseResult(result_key=payload.resultKey,patient_id=patient.id,exercise_slug=payload.exerciseSlug,domain=payload.domain,level=payload.level,score=payload.score,duration_seconds=payload.durationSeconds,response_time_ms=payload.responseTimeMs,completed_at=payload.completedAt)
    db.add(result)
    db.add(RehabSession(patient_id=patient.id,exercise_id=exercise.id,type=exercise.title,scheduled_at=payload.completedAt,duration_minutes=max(1,round(payload.durationSeconds/60)),score=payload.score,status='مكتملة'))
    db.commit(); db.refresh(result)
    return {'id':result.id,'duplicate':False}

@router.get('/notifications')
def notifications(db:Session=Depends(get_db)):
    rows=db.query(Notification).order_by(Notification.created_at.desc()).all()
    return {'items':[{'id':n.id,'type':n.type,'title':n.title,'text':n.text,'createdAt':n.created_at.isoformat(),'read':n.is_read,'patientId':n.patient_id} for n in rows]}

@router.patch('/notifications/read-all')
def mark_all_notifications_read(db:Session=Depends(get_db)):
    db.query(Notification).update({Notification.is_read:True}); db.commit(); return {'ok':True}
@router.patch('/notifications/{notification_id}/read')
def mark_notification_read(notification_id:int,db:Session=Depends(get_db)):
    item=db.get(Notification,notification_id)
    if not item: raise HTTPException(404,'الإشعار غير موجود')
    item.is_read=True; db.commit(); return {'ok':True}

class NotificationReply(BaseModel):
    message: str = Field(min_length=2, max_length=1000)

@router.post('/notifications/{notification_id}/reply',status_code=201)
def reply_to_patient(notification_id:int,payload:NotificationReply,db:Session=Depends(get_db)):
    request=db.get(Notification,notification_id)
    if not request or request.type!='therapist' or not request.patient_id:
        raise HTTPException(404,'طلب التواصل غير موجود')
    patient=db.get(Patient,request.patient_id)
    if not patient: raise HTTPException(404,'ملف المريض غير موجود')
    request.is_read=True
    reply=Notification(patient_id=patient.id,type='therapist_reply',title='رد من المعالج',text=payload.message.strip())
    db.add(reply); db.commit(); db.refresh(reply)
    return {'id':reply.id,'ok':True}

@router.get('/patient-app/notifications')
def patient_app_notifications(db:Session=Depends(get_db),account:PatientAccount=Depends(current_patient_account)):
    rows=db.query(Notification).filter_by(patient_id=account.patient_id).order_by(Notification.created_at.desc()).limit(50).all()
    return {'items':[{'id':n.id,'type':n.type,'title':n.title,'text':n.text,'createdAt':utc_iso(n.created_at),'read':n.is_read} for n in rows]}

@router.patch('/patient-app/notifications/read-all')
def mark_patient_app_notifications_read(db:Session=Depends(get_db),account:PatientAccount=Depends(current_patient_account)):
    db.query(Notification).filter_by(patient_id=account.patient_id).update({Notification.is_read:True})
    db.commit()
    return {'ok':True}

@router.get('/settings')
def get_settings(db:Session=Depends(get_db)):
    item=db.get(TherapistSettings,1)
    return {'profile':item.profile if item else {},'notifications':item.notifications if item else {},'appearance':item.appearance if item else {}}
class SettingsIn(BaseModel):
    profile:dict
    notifications:dict
    appearance:dict
@router.put('/settings')
def save_settings(payload:SettingsIn,db:Session=Depends(get_db)):
    item=db.get(TherapistSettings,1)
    if not item: item=TherapistSettings(id=1); db.add(item)
    item.profile=payload.profile; item.notifications=payload.notifications; item.appearance=payload.appearance
    db.commit(); return {'ok':True}
