import { useEffect, useState } from 'react';
import { Link, NavLink } from 'react-router-dom';
import { Bell, Brain, CalendarDays, ChartNoAxesCombined, ClipboardCheck, FileText, Users, Dumbbell } from 'lucide-react';
import { getWebPreferences } from '../../services/preferences';

const items = [
  ['المرضى', Users, '/therapist/patients'],
  ['التقييمات', ClipboardCheck, '/therapist/assessments'], ['التمارين', Dumbbell, '/therapist/exercises'],
  ['الجلسات', CalendarDays, '/therapist/sessions'], ['التقارير', FileText, '/therapist/reports'],
  ['التحليلات', ChartNoAxesCombined, '/therapist/analytics'], ['الإشعارات', Bell, '/therapist/notifications'],
];

export default function Sidebar({ open, onClose }) {
  const [language, setLanguage] = useState(() => getWebPreferences().language);
  useEffect(() => { const update = () => setLanguage(getWebPreferences().language); window.addEventListener('therapist-preferences-change', update); return () => window.removeEventListener('therapist-preferences-change', update); }, []);
  const labels = language === 'en' ? ['Patients','Assessments','Exercises','Sessions','Reports','Analytics','Notifications'] : items.map(([label]) => label);
  return <>
    {open && <button className="sidebar-backdrop" aria-label="إغلاق القائمة" onClick={onClose} />}
    <aside className={`sidebar ${open ? 'sidebar-open' : ''}`}>
      <Link className="brand" to="/therapist/dashboard" onClick={onClose} aria-label={language === 'en' ? 'Go to dashboard' : 'العودة إلى لوحة التحكم'}>
        <div className="brand-mark"><Brain size={25} /></div>
        <div><strong>{language === 'en' ? 'Rehabilitation' : 'منصة التأهيل'}</strong><span>{language === 'en' ? 'Cognitive Platform' : 'المعرفي'}</span></div>
      </Link>
      <nav className="nav-list" aria-label={language === 'en' ? 'Main navigation' : 'التنقل الرئيسي'}>
        {items.map(([, Icon, to], index) => <NavLink key={to} to={to} onClick={onClose} className={({ isActive }) => `nav-item ${isActive ? 'active' : ''}`}>
          <Icon size={18} /><span>{labels[index]}</span>
        </NavLink>)}
      </nav>
    </aside>
  </>;
}
