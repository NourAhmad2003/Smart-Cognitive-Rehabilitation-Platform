import { useEffect, useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { Activity, ArrowRight, CalendarDays, CheckCircle2, Clock3, FileText, Play, Target, Trash2, UserRound, X } from 'lucide-react';
import { deletePatient, getPatient } from '../../services/dashboardApi';
import { useWebLanguage } from '../../services/preferences';

const labels = { memory: 'الذاكرة', attention: 'الانتباه', reaction_speed: 'سرعة الاستجابة', problem_solving: 'حل المشكلات', visual_perception: 'الإدراك البصري' };

export default function PatientProfile() {
  const language = useWebLanguage();
  const en = language === 'en';
  const { id } = useParams();
  const navigate = useNavigate();
  const [patient, setPatient] = useState(null);
  const [error, setError] = useState('');
  const [deleteOpen, setDeleteOpen] = useState(false);
  const [confirmation, setConfirmation] = useState('');
  const [deleting, setDeleting] = useState(false);

  useEffect(() => { getPatient(id).then(setPatient).catch(e => setError(e.message)); }, [id]);

  async function confirmDelete() {
    if (confirmation.trim().toUpperCase() !== patient.patientCode.toUpperCase()) return;
    setDeleting(true);
    setError('');
    try {
      await deletePatient(id);
      navigate('/therapist/patients', { state: { notice: en ? `${patient.name}'s profile and linked records were deleted.` : `تم حذف ملف ${patient.name} والسجلات المرتبطة به.` } });
    } catch (e) {
      setError(e.message);
      setDeleting(false);
    }
  }

  if (error && !patient) return <div className="patient-profile-page"><div className="error-banner">{error}</div><Link to="/therapist/patients">{en ? 'Back to patients' : 'العودة إلى المرضى'}</Link></div>;
  if (!patient) return <div className="empty-state">{en ? 'Loading patient profile…' : 'جارٍ تحميل ملف المريض…'}</div>;

  return <div className="patient-profile-page">
    <div className="profile-topbar"><div><div className="breadcrumb"><Link to="/therapist/patients">{en ? 'Patients' : 'المرضى'}</Link><ArrowRight size={13}/> {en ? 'Patient profile' : 'ملف المريض'}</div><h1>{en ? 'Patient profile' : 'ملف المريض'}</h1></div><div className="profile-actions"><button className="secondary-button" onClick={() => window.print()}><FileText size={16}/> {en ? 'Print profile' : 'طباعة الملف'}</button><Link className="secondary-button" to={`/therapist/exercises?patientId=${patient.id}`}><Activity size={16}/> {en ? 'Manage exercises' : 'إدارة التمارين'}</Link><Link className="primary-button" to={`/therapist/sessions?patientId=${patient.id}`}><Play size={16}/> {en ? 'Schedule session' : 'جدولة موعد'}</Link></div></div>
    {error && <div className="error-banner" role="alert">{error}</div>}
    <section className="panel patient-hero"><div className="patient-identity"><div className="profile-avatar"><UserRound size={28}/></div><div><div className="identity-title"><h2>{patient.name}</h2><span className="patient-status stable">{patient.status}</span></div><p>{patient.diagnosis}</p><span className="patient-id">{patient.patientCode}</span></div></div><div className="hero-progress"><div><span>{en ? 'Latest assessment' : 'آخر نتيجة تقييم'}</span><strong>{patient.progress}%</strong></div><div className="large-progress"><span style={{ width: `${patient.progress}%` }}/></div><small>{en ? 'From the latest completed assessment' : 'مصدرها آخر تقييم مكتمل'}</small></div></section>
    <div className="profile-grid"><section className="panel info-panel"><div className="section-heading"><div><h3>{en ? 'Personal and medical information' : 'المعلومات الأساسية والطبية'}</h3><p>{en ? 'Information synced from the patient app' : 'البيانات المسجلة من ملف المريض في التطبيق'}</p></div><UserRound size={19}/></div><div className="info-grid"><div><span>{en ? 'Verified email' : 'البريد الإلكتروني المؤكد'}</span><b>{patient.email || '—'}</b></div><div><span>{en ? 'Age' : 'العمر'}</span><b>{patient.age ? (en ? `${patient.age} years` : `${patient.age} سنة`) : '—'}</b></div><div><span>{en ? 'Gender' : 'الجنس'}</span><b>{patient.gender || '—'}</b></div><div><span>{en ? 'Phone' : 'رقم الهاتف'}</span><b>{patient.phone || '—'}</b></div><div><span>{en ? 'Stroke date' : 'تاريخ السكتة'}</span><b>{patient.strokeDate || '—'}</b></div><div><span>{en ? 'Affected side' : 'الجانب المصاب'}</span><b>{patient.affectedSide || '—'}</b></div><div><span>{en ? 'Diagnosis' : 'التشخيص'}</span><b>{patient.diagnosis || patient.condition || '—'}</b></div><div><span>{en ? 'Emergency contact' : 'جهة الطوارئ'}</span><b>{patient.emergencyContact || '—'}</b></div><div><span>{en ? 'Address' : 'العنوان'}</span><b>{patient.address || '—'}</b></div><div><span>{en ? 'Level' : 'المستوى'}</span><b>{patient.level}</b></div><div><span>{en ? 'Registered on' : 'تاريخ التسجيل'}</span><b>{new Date(patient.createdAt).toLocaleDateString(language)}</b></div></div></section><section className="panel treatment-card"><div className="section-heading"><div><h3>{en ? 'Current plan' : 'الخطة الحالية'}</h3><p>{patient.plan?.title || (en ? 'No active plan' : 'لا توجد خطة مفعلة')}</p></div><Target size={19}/></div>{patient.plan ? <><div className="plan-row"><div><strong>{patient.plan.exercises.length} {en ? 'linked exercises' : 'تمارين مرتبطة'}</strong><span>{patient.plan.sessionsPerWeek} {en ? 'sessions per week' : 'جلسات أسبوعيًا'}</span></div><b>{en ? `Week ${patient.plan.currentWeek}` : `الأسبوع ${patient.plan.currentWeek}`}</b></div>{patient.plan.exercises.map(x => <div className="plan-meta" key={x.id}><span><CheckCircle2 size={14}/>{x.title}</span></div>)}</> : <p>{en ? 'Add an exercise from the library to create a plan for this patient.' : 'أضف تمرينًا من المكتبة لإنشاء خطة لهذا المريض.'}</p>}</section></div>
    <div className="profile-grid lower-grid"><section className="panel cognitive-panel"><div className="section-heading"><div><h3>{en ? 'Cognitive profile' : 'الملف المعرفي'}</h3><p>{en ? 'Latest domain scores from assessment' : 'آخر درجات المجالات في التقييم'}</p></div><Activity size={19}/></div>{patient.assessments[0]?.domainScores ? Object.entries(patient.assessments[0].domainScores).map(([domain, score]) => <div className="cognitive-item" key={domain}><div className="cognitive-title"><b>{labels[domain] || domain}</b><strong>{Math.round(score)}%</strong></div><div className="cognitive-track"><span style={{ width: `${score}%` }}/></div></div>) : <div className="empty-state">{en ? 'No assessment scores recorded.' : 'لا توجد درجات تقييم مسجلة.'}</div>}</section><section className="panel profile-sessions"><div className="section-heading"><div><h3>{en ? 'Sessions and assessments' : 'الجلسات والتقييمات'}</h3><p>{en ? 'Latest saved records' : 'أحدث السجلات المحفوظة'}</p></div><CalendarDays size={19}/></div>{patient.sessions.map(s => <div className="profile-session-row" key={`s${s.id}`}><span><Clock3 size={14}/> {s.type}</span><small>{new Date(s.scheduledAt).toLocaleDateString(language)} · {s.status} {s.score != null ? `· ${s.score}%` : ''}</small></div>)}{patient.assessments.map(a => <div className="profile-session-row" key={`a${a.id}`}><span>{a.type}</span><small>{new Date(a.assessedAt).toLocaleDateString(language)} · {a.status} {a.score != null ? `· ${Math.round(a.score)}%` : ''}</small></div>)}{!patient.sessions.length && !patient.assessments.length && <div className="empty-state">{en ? 'No records yet.' : 'لا توجد سجلات بعد.'}</div>}</section></div>

    <section className="panel patient-danger-zone"><div><h3>{en ? 'Danger zone' : 'إجراءات خطرة'}</h3><p>{en ? 'Deleting a patient permanently removes their profile, account, appointments, assessments, exercise results, and notifications.' : 'حذف المريض يزيل نهائيًا ملفه وحسابه ومواعيده وتقييماته ونتائج تمارينه وتنبيهاته.'}</p></div><button className="danger-outline" onClick={() => { setConfirmation(''); setDeleteOpen(true); }}><Trash2 size={16}/>{en ? 'Delete patient' : 'حذف المريض'}</button></section>

    {deleteOpen && <div className="modal-backdrop" role="presentation" onClick={() => !deleting && setDeleteOpen(false)}><section className="panel patient-delete-modal" role="dialog" aria-modal="true" aria-labelledby="delete-patient-title" onClick={e => e.stopPropagation()}><div className="section-heading"><div><h2 id="delete-patient-title">{en ? 'Delete patient?' : 'حذف المريض؟'}</h2><p>{en ? `This permanently deletes ${patient.name} and all linked records.` : `سيؤدي هذا إلى حذف ${patient.name} وجميع سجلاته المرتبطة نهائيًا.`}</p></div><button className="icon-button" onClick={() => setDeleteOpen(false)} disabled={deleting} aria-label={en ? 'Close' : 'إغلاق'}><X size={18}/></button></div><label className="delete-confirm-label">{en ? `Type ${patient.patientCode} to confirm` : `اكتبي رمز المريض ${patient.patientCode} للتأكيد`}<input autoFocus value={confirmation} onChange={e => setConfirmation(e.target.value)} /></label><div className="review-actions"><button className="secondary-button" onClick={() => setDeleteOpen(false)} disabled={deleting}>{en ? 'Keep patient' : 'إلغاء'}</button><button className="danger-solid" onClick={confirmDelete} disabled={deleting || confirmation.trim().toUpperCase() !== patient.patientCode.toUpperCase()}><Trash2 size={15}/>{deleting ? (en ? 'Deleting…' : 'جارٍ الحذف…') : (en ? 'Delete permanently' : 'حذف نهائي')}</button></div></section></div>}
  </div>;
}
