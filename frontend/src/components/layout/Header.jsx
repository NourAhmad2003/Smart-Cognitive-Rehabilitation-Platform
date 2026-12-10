import { useEffect, useRef, useState } from 'react';
import { Bell, CheckCheck, ChevronLeft, Menu, Search, X } from 'lucide-react';
import { useNavigate } from 'react-router-dom';
import { getAssessments, getExercises, getNotifications, getPatients, getSessions } from '../../services/dashboardApi';
import { getWebPreferences } from '../../services/preferences';

export default function Header({ onMenuClick }) {
  const [open, setOpen] = useState(false);
  const [searchOpen, setSearchOpen] = useState(false);
  const [query, setQuery] = useState('');
  const [results, setResults] = useState([]);
  const [searching, setSearching] = useState(false);
  const [notifications, setNotifications] = useState([]);
  const [unreadCount, setUnreadCount] = useState(0);
  const [language, setLanguage] = useState(() => getWebPreferences().language);
  const notificationsRef = useRef(null);
  const searchRef = useRef(null);
  const searchInputRef = useRef(null);
  const navigate = useNavigate();

  useEffect(() => {
    const update = () => setLanguage(getWebPreferences().language);
    window.addEventListener('therapist-preferences-change', update);
    return () => window.removeEventListener('therapist-preferences-change', update);
  }, []);

  useEffect(() => {
    const closeOutside = event => {
      if (!notificationsRef.current?.contains(event.target)) setOpen(false);
      if (!searchRef.current?.contains(event.target)) setSearchOpen(false);
    };
    const closeOnEscape = event => { if (event.key === 'Escape') { setOpen(false); setSearchOpen(false); } };
    document.addEventListener('pointerdown', closeOutside);
    document.addEventListener('keydown', closeOnEscape);
    return () => { document.removeEventListener('pointerdown', closeOutside); document.removeEventListener('keydown', closeOnEscape); };
  }, []);

  useEffect(() => {
    if (!open) return;
    getNotifications().then(r => { setUnreadCount(r.items.filter(item => !item.read).length); setNotifications(r.items.slice(0, 5)); }).catch(() => { setNotifications([]); setUnreadCount(0); });
  }, [open]);

  useEffect(() => {
    if (!searchOpen) return;
    const timer = window.setTimeout(() => searchInputRef.current?.focus(), 20);
    return () => window.clearTimeout(timer);
  }, [searchOpen]);

  useEffect(() => {
    const term = query.trim();
    if (!searchOpen || term.length < 2) { setResults([]); return; }
    let active = true;
    const timer = window.setTimeout(async () => {
      setSearching(true);
      try {
        const [patients, sessions, assessments, exercises, notices] = await Promise.all([
          getPatients(term), getSessions(term), getAssessments(term), getExercises('', term), getNotifications(),
        ]);
        if (!active) return;
        setResults([
          ...patients.items.map(p => ({ key: `p${p.id}`, title: p.name, detail: `${p.patientCode} · ${p.condition}`, href: `/therapist/patients/${p.id}` })),
          ...sessions.items.slice(0, 6).map(s => ({ key: `s${s.id}`, title: s.type, detail: `${s.patient} · ${new Date(s.scheduledAt).toLocaleDateString(language === 'ar' ? 'ar' : 'en')}`, href: `/therapist/sessions?search=${encodeURIComponent(term)}` })),
          ...assessments.items.slice(0, 6).map(a => ({ key: `a${a.id}`, title: a.type, detail: `${a.patient} · ${a.status}`, href: `/therapist/assessments?search=${encodeURIComponent(term)}` })),
          ...exercises.items.slice(0, 6).map(x => ({ key: `e${x.id}`, title: x.title, detail: x.domain, href: `/therapist/exercises?search=${encodeURIComponent(term)}` })),
          ...notices.items.filter(n => `${n.title} ${n.text}`.toLowerCase().includes(term.toLowerCase())).slice(0, 5).map(n => ({ key: `n${n.id}`, title: n.title, detail: n.text, href: '/therapist/notifications' })),
        ].slice(0, 16));
      } catch (_) { if (active) setResults([]); }
      finally { if (active) setSearching(false); }
    }, 220);
    return () => { active = false; window.clearTimeout(timer); };
  }, [query, searchOpen, language]);

  const unread = unreadCount;
  const en = language === 'en';
  const openResult = href => { setSearchOpen(false); setQuery(''); navigate(href); };
  const quickSearch = <div className={`header-search-wrap ${searchOpen ? 'is-open' : ''}`} ref={searchRef}>
    <button className="icon-button" onClick={() => { setOpen(false); setSearchOpen(value => !value); }} aria-label={en ? 'Search the portal' : 'ابحث في البوابة'} title={en ? 'Search' : 'بحث'}><Search size={19}/></button>
    {searchOpen && <div className="global-search-popover" role="dialog" aria-label={en ? 'Portal search' : 'البحث في البوابة'}>
      <div className="global-search-input"><Search size={17}/><input ref={searchInputRef} value={query} onChange={e => setQuery(e.target.value)} onKeyDown={e => { if (e.key === 'Enter' && results[0]) openResult(results[0].href); }} placeholder={en ? 'Search patients, sessions, assessments, exercises…' : 'ابحث عن مريض أو جلسة أو تقييم أو تمرين…'}/>{query && <button onClick={() => setQuery('')} aria-label={en ? 'Clear search' : 'مسح البحث'}><X size={16}/></button>}</div>
      <div className="global-search-results">{searching && <div className="global-search-empty">{en ? 'Searching…' : 'جارٍ البحث…'}</div>}{!searching && query.trim().length < 2 && <div className="global-search-empty">{en ? 'Type at least 2 characters to search the portal.' : 'اكتب حرفين على الأقل للبحث في بيانات البوابة.'}</div>}{!searching && query.trim().length >= 2 && results.map(item => <button key={item.key} onClick={() => openResult(item.href)}><span><strong>{item.title}</strong><small>{item.detail}</small></span><ChevronLeft size={15}/></button>)}{!searching && query.trim().length >= 2 && !results.length && <div className="global-search-empty">{en ? 'No matching items found.' : 'لا توجد نتائج مطابقة.'}</div>}</div>
      <div className="global-search-footer">{en ? 'Search covers patients, sessions, assessments, exercises, and notifications.' : 'يشمل البحث المرضى والجلسات والتقييمات والتمارين والإشعارات.'}</div>
    </div>}
  </div>;

  return <header className="topbar">
    <div className="topbar-right"><button className="icon-button mobile-menu" onClick={onMenuClick} aria-label={en ? 'Open menu' : 'فتح القائمة'}><Menu size={22}/></button><div className="topbar-title"><span className="eyebrow">{en ? 'Therapist Portal' : 'بوابة المعالج'}</span><strong>{en ? 'Dashboard' : 'لوحة التحكم الرئيسية'}</strong></div></div>
    <div className="topbar-left">
      {quickSearch}
      <div className="header-notification-wrap" ref={notificationsRef}>
        <button className={`icon-button notification-button ${open ? 'notification-open' : ''}`} onClick={() => { setSearchOpen(false); setOpen(value => !value); }} aria-label={en ? 'Notifications' : 'الإشعارات'} title={en ? 'Notifications' : 'الإشعارات'}><Bell size={19}/>{unread > 0 && <span/>}</button>
        {open && <div className="notification-popover">
          <div className="notification-popover-head"><div><strong>{en ? 'Notifications' : 'الإشعارات'}</strong><span>{en ? `${unread} unread` : `${unread} غير مقروءة`}</span></div><button onClick={() => { setOpen(false); navigate('/therapist/notifications'); }}><CheckCheck size={15}/> {en ? 'Open center' : 'فتح المركز'}</button></div>
          <div className="notification-popover-list">{notifications.map(item => <button key={item.id} onClick={() => { setOpen(false); navigate('/therapist/notifications'); }}><i className={item.read ? 'read' : ''}/><div><strong>{item.title}</strong><span>{item.text}</span></div><ChevronLeft size={14}/></button>)}{!notifications.length && <p className="global-search-empty">{en ? 'No notifications yet.' : 'لا توجد إشعارات بعد.'}</p>}</div>
          <button className="notification-popover-footer" onClick={() => { setOpen(false); navigate('/therapist/notifications'); }}>{en ? 'View all notifications' : 'عرض كل الإشعارات'} <ChevronLeft size={14}/></button>
        </div>}
      </div>
      <button className="doctor-profile doctor-profile-button" onClick={() => navigate('/therapist/settings?section=profile', { state: { openProfile: Date.now() } })} aria-label={en ? 'Open therapist profile' : 'فتح الملف الشخصي للطبيب'}><div className="avatar">{en ? 'AM' : 'د'}</div><div><strong>{en ? 'Dr. Ahmed Mohamed' : 'د. أحمد محمد'}</strong><small>{en ? 'Therapist' : 'معالج'}</small></div></button>
    </div>
  </header>;
}
