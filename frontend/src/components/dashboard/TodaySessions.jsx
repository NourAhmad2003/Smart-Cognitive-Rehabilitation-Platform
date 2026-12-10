import { ArrowLeft, Clock3 } from 'lucide-react';
import { useNavigate } from 'react-router-dom';
import { useWebLanguage } from '../../services/preferences';
import { patientInitials } from '../../utils/patientInitials';

function getSessionName(session, language) {
  return session.patientName || session.patient?.name || (typeof session.patient === 'string' ? session.patient : '') || session.name || (language === 'en' ? 'Patient' : 'المريض');
}

function getSessionType(session, language) {
  return session.sessionType || session.exerciseName || session.type || (language === 'en' ? 'Rehabilitation session' : 'جلسة تأهيل');
}

function getSessionTime(session, language) {
  const rawTime = session.time || session.scheduledAt || session.startTime || session.dateTime;
  if (!rawTime) return language === 'en' ? 'Time not specified' : 'الوقت غير محدد';
  if (typeof rawTime === 'string' && /^\d{1,2}:\d{2}/.test(rawTime)) return rawTime;

  const date = new Date(rawTime);
  if (Number.isNaN(date.getTime())) return String(rawTime);
  return new Intl.DateTimeFormat(language, { hour: '2-digit', minute: '2-digit' }).format(date);
}

function getSessionStatus(session, language) {
  const status = String(session.status || '').toLowerCase();
  const completed = ['completed', 'complete', 'done', 'مكتملة'].includes(status);
  return language === 'en' ? (completed ? 'Completed' : 'Upcoming') : (completed ? 'مكتملة' : 'قادمة');
}

export default function TodaySessions({ sessions = [], loading = false }) {
  const language = useWebLanguage();
  const navigate = useNavigate();
  return (
    <section className="panel">
      <div className="panel-heading">
        <div><h2>جلسات اليوم</h2><p>أقرب الجلسات المجدولة</p></div>
        <button className="text-button" onClick={() => navigate('/therapist/sessions')}>عرض الكل <ArrowLeft size={15} /></button>
      </div>
      {loading ? (
        <div className="dashboard-empty" role="status">جاري تحميل الجلسات...</div>
      ) : sessions.length === 0 ? (
        <div className="dashboard-empty">لا توجد تفاصيل جلسات اليوم لعرضها.</div>
      ) : (
        <div className="session-list">
          {sessions.map((session, index) => {
            const name = getSessionName(session, language);
            const status = getSessionStatus(session, language);
            const key = session.id || name + '-' + getSessionTime(session, language) + '-' + index;
            return (
              <div className="session-row" key={key}>
                <div className="patient-mini">
                  <div className="mini-avatar">{patientInitials(name, language)}</div>
                  <div><strong>{name}</strong><span>{getSessionType(session, language)}</span></div>
                </div>
                <div className="session-time"><Clock3 size={15} />{getSessionTime(session, language)}</div>
                <span className={'status-pill ' + (status === 'مكتملة' || status === 'Completed' ? 'success' : 'info')}>{status}</span>
              </div>
            );
          })}
        </div>
      )}
    </section>
  );
}
