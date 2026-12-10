from datetime import datetime, date, time, timedelta
from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from sqlalchemy import func
from app.db import get_db
from app.models import Assessment, Notification, Patient, RehabSession, Exercise

router=APIRouter(prefix='/therapist',tags=['Therapist'])

@router.get('/dashboard')
def therapist_dashboard(db:Session=Depends(get_db)):
    today=date.today()
    total=db.query(Patient).count()
    statuses={row[0]:row[1] for row in db.query(Patient.status,func.count(Patient.id)).group_by(Patient.status).all()}
    sessions_today=db.query(RehabSession,Patient).join(Patient).filter(func.date(RehabSession.scheduled_at)==today).order_by(RehabSession.scheduled_at).all()
    completed=db.query(Assessment.score).filter(Assessment.status=='مكتمل',Assessment.score.isnot(None)).all()
    before=db.query(Assessment.score).filter(Assessment.status=='مكتمل',Assessment.score.isnot(None),Assessment.assessed_at<datetime.utcnow()-timedelta(days=30)).all()
    avg=lambda vals: round(sum(float(v[0]) for v in vals)/len(vals)) if vals else 0
    follow=sum(v for k,v in statuses.items() if 'متابعة' in k)
    review=sum(v for k,v in statuses.items() if 'مراجعة' in k)
    recs=[]
    for p in db.query(Patient).filter(Patient.status.in_(['يحتاج متابعة','يحتاج مراجعة'])).limit(4).all():
        recs.append({'patient':p.name,'patientId':p.id,'reason':'راجع الخطة والنتائج وسجّل الإجراء المناسب.','priority':'high' if 'مراجعة' in p.status else 'medium'})
    return {'stats':{'totalPatients':total,'todaySessions':len(sessions_today),'needsReview':review+follow,'averageImprovement':max(0,avg(completed)-avg(before))},'patientStatus':{'stable':statuses.get('مستقر',0),'followUp':follow,'review':review},'todaySessions':[{'id':s.id,'patient':p.name,'patientId':p.id,'type':s.type,'time':s.scheduled_at.strftime('%H:%M'),'status':s.status,'duration':s.duration_minutes} for s,p in sessions_today],'aiRecommendations':recs}
