from datetime import date, datetime, time, timedelta
from sqlalchemy.orm import Session
from app.core.domains import CORE_DOMAINS
from app.models import Assessment, Exercise, Notification, Patient, PatientAccount, PlanExercise, RehabSession, TherapistSettings, TreatmentPlan
from app.core.security import hash_password

DEMO_PATIENTS = [
    ("أحمد محمد", 42, "إصابة دماغية مكتسبة", "متوسط", "مستقر"),
    ("سارة علي", 35, "ضعف الانتباه", "متقدم", "مستقر"),
    ("محمد حسن", 51, "تأهيل معرفي", "مبتدئ", "يحتاج متابعة"),
    ("ليان خالد", 29, "مشاكل الذاكرة", "متوسط", "مستقر"),
    ("عمر يوسف", 47, "سرعة الاستجابة", "متوسط", "يحتاج مراجعة"),
    ("نور أحمد", 38, "الوظائف التنفيذية", "متقدم", "مستقر"),
    ("ياسر محمود", 56, "الانتباه والذاكرة", "مبتدئ", "يحتاج متابعة"),
    ("ريم سامي", 32, "الإدراك البصري", "متوسط", "مستقر"),
]
DEMO_EXERCISES = [
    ("memory_sequence", "تذكر التسلسل", "memory", "متوسط", 8, "تذكر ترتيب العناصر ثم إعادة بنائها بالترتيب الصحيح.", 82),
    ("memory_pairs", "مطابقة الوجوه والرموز", "memory", "متوسط", 7, "اربط بين العناصر وتذكر الأزواج الصحيحة.", 79),
    ("attention_target", "صيد الهدف", "attention", "مبتدئ", 6, "حدد الهدف الصحيح بين محفزات متشابهة.", 91),
    ("attention_path", "المسار البصري", "attention", "متقدم", 9, "تابع المسار المطلوب وتجنب المشتتات.", 68),
    ("reaction_tap", "استجابة سريعة", "reaction_speed", "متوسط", 5, "استجب للمحفز بأسرع وقت مع الحفاظ على الدقة.", 74),
    ("problem_order", "ترتيب الخطوات", "problem_solving", "متقدم", 10, "رتب خطوات الحل للوصول إلى النتيجة.", 63),
    ("visual_match", "مطابقة الأشكال", "visual_perception", "مبتدئ", 7, "اختر الشكل المطابق من بين أشكال متقاربة.", 77),
    ("visual_pattern", "إكمال النمط البصري", "visual_perception", "متوسط", 8, "أكمل النمط وفق ترتيب العناصر الظاهرة.", 72),
]


def seed_demo_data(db: Session) -> None:
    if db.query(Patient).first():
        demo_patient = db.query(Patient).filter_by(patient_code="P-1001").first()
        demo_account = db.query(PatientAccount).filter_by(email="demo@patient.app").first()
        if demo_patient and not demo_account:
            db.add(PatientAccount(
                patient_id=demo_patient.id,
                email="demo@patient.app",
                password_hash=hash_password("123456"),
                email_verified=True,
            ))
            db.commit()
        return

    now = datetime.now()
    domain_ids = [item["id"] for item in CORE_DOMAINS]
    patients = []
    for index, (name, age, condition, level, status) in enumerate(DEMO_PATIENTS, start=1):
        patient = Patient(
            patient_code=f"P-{1000 + index}",
            name=name,
            age=age,
            condition=condition,
            diagnosis=condition,
            level=level,
            status=status,
            rehab_start_date=now - timedelta(days=45 + index * 4),
            assigned_domains=domain_ids,
        )
        db.add(patient)
        patients.append(patient)

    for slug, title, domain, level, duration, description, completion in DEMO_EXERCISES:
        db.add(Exercise(slug=slug, title=title, domain=domain, level=level, duration_minutes=duration, description=description, completion_rate=completion))
    db.flush()
    db.add(PatientAccount(
        patient_id=patients[0].id,
        email="demo@patient.app",
        password_hash=hash_password("123456"),
        email_verified=True,
    ))

    exercises = db.query(Exercise).all()
    for index, patient in enumerate(patients):
        plan = TreatmentPlan(patient_id=patient.id, title="تحسين " + CORE_DOMAINS[index % len(CORE_DOMAINS)]["label"], sessions_per_week=3, current_week=4 + index % 4)
        db.add(plan)
        db.flush()
        for exercise in exercises:
            if exercise.domain in (domain_ids[index % len(domain_ids)], domain_ids[(index + 1) % len(domain_ids)]):
                db.add(PlanExercise(plan_id=plan.id, exercise_id=exercise.id, level=patient.level))

        old_score = 52 + index * 3
        current_score = min(94, old_score + 8 + (index % 4) * 2)
        db.add(Assessment(
            patient_id=patient.id, type="التقييم المعرفي الأولي",
            domains=domain_ids, domain_scores={d: max(40, old_score + (n * 2)) for n, d in enumerate(domain_ids)},
            assessed_at=now - timedelta(days=30), duration_minutes=25, score=old_score, status="مكتمل",
        ))
        latest_scores = {d: max(35, min(98, current_score + (n * 3) - (index % 3) * 4)) for n, d in enumerate(domain_ids)}
        db.add(Assessment(
            patient_id=patient.id, type="إعادة تقييم معرفي",
            domains=domain_ids, domain_scores=latest_scores,
            assessed_at=now - timedelta(days=index % 4), duration_minutes=22, score=sum(latest_scores.values()) / len(latest_scores), status="مكتمل",
        ))
        scheduled_date = now.replace(hour=10 + index % 5, minute=0, second=0, microsecond=0) + timedelta(days=index % 3)
        db.add(RehabSession(patient_id=patient.id, exercise_id=exercises[index % len(exercises)].id, type=exercises[index % len(exercises)].title, scheduled_at=scheduled_date, duration_minutes=30, score=current_score if index % 3 == 0 else None, status="مكتملة" if index % 3 == 0 else "مجدولة"))

    db.flush()
    db.add(Notification(type="session", title="جلسة تأهيل مجدولة", text="تمت إضافة جلسة جديدة إلى جدول المريض.", patient_id=patients[0].id, is_read=False))
    db.add(Notification(type="assessment", title="نتيجة تقييم جديدة", text="أصبحت نتيجة إعادة التقييم متاحة للمراجعة.", patient_id=patients[2].id, is_read=False))
    db.add(TherapistSettings(
        id=1,
        profile={"name": "د. أحمد محمد", "title": "معالج معرفي", "email": "ahmad@example.com", "phone": "", "bio": ""},
        notifications={"email": True, "sessions": True, "reports": True, "reminderMinutes": 30},
        appearance={"compact": False},
    ))
    db.commit()
