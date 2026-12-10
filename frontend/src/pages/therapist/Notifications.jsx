import { useEffect, useMemo, useState } from 'react';
import { Bell, CalendarDays, Check, CheckCheck, ChevronLeft, Clock3, FileText, Info, Send, Settings2, UserRound } from 'lucide-react';
import { getNotifications, markAllRead, markRead, replyToPatient } from '../../services/dashboardApi';
import { useWebLanguage } from '../../services/preferences';

const icons = { session: CalendarDays, report: FileText, assessment: FileText, patient: UserRound, therapist: UserRound, therapist_reply: UserRound, system: Settings2 };
const tones = { session: 'blue', report: 'purple', assessment: 'purple', patient: 'teal', therapist: 'orange', therapist_reply: 'teal', system: 'orange' };

export default function Notifications() {
  const language = useWebLanguage();
  const [items, setItems] = useState([]), [filter, setFilter] = useState('all'), [error, setError] = useState('');
  const [replyId, setReplyId] = useState(null), [draft, setDraft] = useState(''), [sending, setSending] = useState(false);
  const load = () => getNotifications().then(r => setItems(r.items)).catch(e => setError(e.message));
  useEffect(() => { load(); }, []);
  const filtered = useMemo(() => filter === 'unread' ? items.filter(x => !x.read) : items, [items, filter]);
  const unread = items.filter(x => !x.read).length;
  async function read(id) { try { await markRead(id); load(); } catch (e) { setError(e.message); } }
  async function readAll() { try { await markAllRead(); load(); } catch (e) { setError(e.message); } }
  async function sendReply(id) {
    if (draft.trim().length < 2) return;
    setSending(true); setError('');
    try { await replyToPatient(id, draft.trim()); setReplyId(null); setDraft(''); await load(); }
    catch (e) { setError(e.message); }
    finally { setSending(false); }
  }
  return <div className="notifications-page">
    <div className="page-intro notifications-intro"><div><h1>الإشعارات</h1><p>تابع رسائل المرضى ورد عليها مباشرة؛ سيصل ردك إلى تطبيق المريض.</p></div><button className="primary-button notification-mark-all" onClick={readAll} disabled={!unread}><CheckCheck size={16}/> تحديد الكل كمقروء</button></div>
    {error && <div className="error-banner" role="alert">{error}<button onClick={() => setError('')}>×</button></div>}
    <div className="notification-kpis"><div className="notification-kpi"><div className="notification-kpi-icon blue"><Bell size={19}/></div><div><span>إجمالي الإشعارات</span><strong>{items.length}</strong><small>من قاعدة البيانات</small></div></div><div className="notification-kpi"><div className="notification-kpi-icon red"><Info size={19}/></div><div><span>غير مقروءة</span><strong>{unread}</strong><small>تحتاج انتباهك</small></div></div><div className="notification-kpi"><div className="notification-kpi-icon teal"><CalendarDays size={19}/></div><div><span>رسائل المرضى</span><strong>{items.filter(x => x.type === 'therapist').length}</strong><small>طلبات تواصل واردة</small></div></div><div className="notification-kpi"><div className="notification-kpi-icon green"><Check size={19}/></div><div><span>آخر تحديث</span><strong>{items.length ? 'متاح' : '—'}</strong><small>مصدره النظام</small></div></div></div>
    <section className="panel notifications-panel"><div className="notifications-toolbar"><div><h2>التنبيهات</h2><p>افتح الرسالة للرد، أو علّم التنبيه كمقروء.</p></div><div className="notification-tabs"><button className={filter === 'all' ? 'active' : ''} onClick={() => setFilter('all')}>الكل <b>{items.length}</b></button><button className={filter === 'unread' ? 'active' : ''} onClick={() => setFilter('unread')}>غير مقروء <b>{unread}</b></button></div></div>
      <div className="notification-list">{filtered.map(item => { const Icon = icons[item.type] || Bell; return <article key={item.id} className={`notification-row ${item.read ? 'read' : 'unread'}`}><div className={`notification-icon ${tones[item.type] || 'blue'}`}><Icon size={18}/></div><div className="notification-copy"><div className="notification-title"><strong>{item.title}</strong>{!item.read && <span className="unread-dot"/>}</div><p>{item.text}</p><small><Clock3 size={12}/> {new Date(item.createdAt).toLocaleString(language, { dateStyle: 'medium', timeStyle: 'short' })}</small>{item.type === 'therapist' && <div className="reply-tools">{replyId === item.id ? <><textarea value={draft} onChange={e => setDraft(e.target.value)} maxLength={1000} rows={3} placeholder="اكتب ردًا قصيرًا للمريض"/><div><button className="primary-button" disabled={sending || draft.trim().length < 2} onClick={() => sendReply(item.id)}><Send size={14}/>{sending ? 'جارٍ الإرسال…' : 'إرسال الرد'}</button><button className="secondary-button" onClick={() => { setReplyId(null); setDraft(''); }}>إلغاء</button></div></> : <button className="secondary-button" onClick={() => { setReplyId(item.id); setDraft(''); }}><Send size={14}/> الرد على المريض</button>}</div>}</div><button className="notification-action" onClick={() => read(item.id)} disabled={item.read}>{item.read ? 'مقروء' : 'تحديد كمقروء'}<ChevronLeft size={14}/></button></article> })}{!filtered.length && <div className="empty-state">لا توجد إشعارات.</div>}</div>
    </section>
  </div>;
}
