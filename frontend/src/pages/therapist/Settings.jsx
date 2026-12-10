import { useEffect, useState } from 'react';
import { useLocation } from 'react-router-dom';
import { Bell, Check, ChevronLeft, Clock3, LockKeyhole, Palette, Save, ShieldCheck, UserRound } from 'lucide-react';
import { getSettings, saveSettings } from '../../services/dashboardApi';
import { getWebPreferences, saveWebPreferences } from '../../services/preferences';

const sections = [
  { id: 'profile', label: 'الملف الشخصي', icon: UserRound },
  { id: 'notifications', label: 'الإشعارات', icon: Bell },
  { id: 'security', label: 'الأمان والخصوصية', icon: ShieldCheck },
  { id: 'appearance', label: 'المظهر', icon: Palette },
];

export default function Settings() {
  const location = useLocation();
  const [active, setActive] = useState('profile');
  const [saved, setSaved] = useState(false);
  const [email, setEmail] = useState(true);
  const [sessions, setSessions] = useState(true);
  const [reports, setReports] = useState(true);
  const [compact, setCompact] = useState(() => getWebPreferences().compact);
  const [fontSize, setFontSize] = useState(() => getWebPreferences().fontSize);
  const [theme, setTheme] = useState(() => getWebPreferences().theme);
  const [language, setLanguage] = useState(() => getWebPreferences().language);
  const [profile, setProfile] = useState({ name: 'د. أحمد محمد', title: 'معالج معرفي', email: 'ahmad@example.com', phone: '', bio: '' });
  const [reminderMinutes, setReminderMinutes] = useState('30');
  const [error, setError] = useState('');
  const localizedProfileValue = (field) => {
    const values = field === 'name'
      ? { 'د. أحمد محمد': 'Dr. Ahmed Mohamed', 'Dr. Ahmed Mohamed': 'د. أحمد محمد' }
      : { 'معالج معرفي': 'Cognitive therapist', 'Cognitive therapist': 'معالج معرفي' };
    const value = profile[field] || '';
    return language === 'en' ? (values[value] && !/^[A-Za-z]/.test(value) ? values[value] : value) : (values[value] && /^[A-Za-z]/.test(value) ? values[value] : value);
  };

  useEffect(() => {
    if (new URLSearchParams(location.search).get('section') === 'profile') setActive('profile');
  }, [location.search, location.state]);

  useEffect(() => { getSettings().then((data) => {
    if (data.profile && Object.keys(data.profile).length) setProfile((p) => ({ ...p, ...data.profile }));
    if (data.notifications) { setEmail(data.notifications.email ?? true); setSessions(data.notifications.sessions ?? true); setReports(data.notifications.reports ?? true); setReminderMinutes(String(data.notifications.reminderMinutes ?? 30)); }
    if (data.appearance) {
      setCompact(data.appearance.compact ?? false);
      setFontSize(data.appearance.fontSize || getWebPreferences().fontSize);
      saveWebPreferences({ compact: data.appearance.compact ?? false, fontSize: data.appearance.fontSize || getWebPreferences().fontSize });
    }
  }).catch((e) => setError(e.message)); }, []);

  useEffect(() => {
    if (!saved) return;
    const timer = window.setTimeout(() => setSaved(false), 1800);
    return () => window.clearTimeout(timer);
  }, [saved]);

  const save = async () => { setError(''); try { await saveSettings({ profile, notifications: { email, sessions, reports, reminderMinutes: Number(reminderMinutes) }, appearance: { compact, theme, language, fontSize } }); setSaved(true); } catch (e) { setError(e.message); } };

  return (
    <div className="settings-page">
      <div className="page-intro settings-intro">
        <div><h1>الإعدادات</h1><p>تحكم في بيانات الحساب والإشعارات والمظهر من مكان واحد.</p></div>
        <button className="primary-button" onClick={save}><Save size={16}/> حفظ التغييرات</button>
      </div>

      {saved && <div className="save-toast"><Check size={16}/> تم حفظ التغييرات بنجاح</div>}
      {error && <div className="error-banner" role="alert">{error}</div>}

      <div className="settings-layout">
        <aside className="panel settings-nav">
          <button type="button" className="settings-user settings-user-button" onClick={() => setActive('profile')} aria-label={language === 'en' ? 'Open profile settings' : 'فتح إعدادات الملف الشخصي'}><div className="settings-avatar">{language === 'en' ? 'AM' : 'د'}</div><div><strong>د. أحمد محمد</strong><span>معالج معرفي</span></div></button>
          <div className="settings-nav-list">{sections.map(({ id, label, icon: Icon }) => <button key={id} className={active === id ? 'active' : ''} onClick={() => setActive(id)}><Icon size={17}/><span>{label}</span><ChevronLeft size={14}/></button>)}</div>
        </aside>

        <section className="panel settings-content">
          {active === 'profile' && <>
            <div className="settings-section-heading"><div><h2>الملف الشخصي</h2><p>المعلومات الأساسية التي تظهر داخل المنصة.</p></div><UserRound size={20}/></div>
            <div className="settings-form-grid">
              <label><span>الاسم الكامل</span><input value={localizedProfileValue('name')} onChange={e=>setProfile({...profile,name:e.target.value})} /></label>
              <label><span>المسمى الوظيفي</span><input value={localizedProfileValue('title')} onChange={e=>setProfile({...profile,title:e.target.value})} /></label>
              <label><span>البريد الإلكتروني</span><input value={profile.email||''} type="email" onChange={e=>setProfile({...profile,email:e.target.value})} /></label>
              <label><span>رقم الهاتف</span><input value={profile.phone||''} onChange={e=>setProfile({...profile,phone:e.target.value})} /></label>
              <label className="full"><span>نبذة مختصرة</span><textarea value={profile.bio||''} onChange={e=>setProfile({...profile,bio:e.target.value})} rows="4" /></label>
            </div>
          </>}

          {active === 'notifications' && <>
            <div className="settings-section-heading"><div><h2>إعدادات الإشعارات</h2><p>اختر التنبيهات التي تريد استقبالها أثناء العمل.</p></div><Bell size={22} className="settings-heading-icon"/></div>
            <div className="settings-option-list">
              <Toggle title="تنبيهات البريد الإلكتروني" text="استقبال ملخصات وتحديثات مهمة على البريد." value={email} onChange={setEmail}/>
              <Toggle title="تذكير الجلسات" text="تنبيه قبل بدء الجلسات المجدولة." value={sessions} onChange={setSessions}/>
              <Toggle title="جاهزية التقارير" text="تنبيه عند اكتمال تقرير يحتاج إلى مراجعة." value={reports} onChange={setReports}/>
            </div>
            <div className="settings-info"><Clock3 size={17}/><div><strong>توقيت التذكيرات</strong><span>تفضيل محفوظ؛ إرسال التذكيرات الفعلي يحتاج خدمة إشعارات.</span></div><select value={reminderMinutes} onChange={e=>setReminderMinutes(e.target.value)}><option value="15">15 دقيقة</option><option value="30">30 دقيقة</option><option value="60">ساعة</option></select></div>
          </>}

          {active === 'security' && <>
            <div className="settings-section-heading"><div><h2>الأمان والخصوصية</h2><p>إدارة خيارات حماية الحساب وبيانات المرضى.</p></div><LockKeyhole size={22} className="settings-heading-icon"/></div>
            <div className="security-cards"><div><ShieldCheck size={18}/><strong>حماية بيانات المرضى</strong><p>بوابة التطوير الحالية لا تحتوي بعد على تسجيل دخول أو صلاحيات وصول.</p><span>يلزم تفعيلها قبل استخدام بيانات حقيقية</span></div><div><LockKeyhole size={18}/><strong>حسابات المستخدمين</strong><p>إدارة كلمات المرور والجلسات غير متاحة في هذه النسخة.</p></div></div>
            <div className="settings-info"><ShieldCheck size={17}/><div><strong>الخصوصية</strong><span>بيانات هذا المشروع تجريبية؛ يلزم إعداد المصادقة قبل النشر.</span></div></div>
          </>}

          {active === 'appearance' && <>
            <div className="settings-section-heading"><div><h2>المظهر واللغة</h2><p>تتغير الألوان والاتجاه فورًا، واحفظ التفضيلات لتبقى في زياراتك القادمة.</p></div><Palette size={22} className="settings-heading-icon"/></div>
            <div className="preference-controls"><label><span>الثيم</span><select value={theme} onChange={e => { const value=e.target.value; setTheme(value); saveWebPreferences({ theme:value }); }}><option value="light">نهاري</option><option value="dark">ليلي</option></select></label><label><span>لغة الواجهة</span><select value={language} onChange={e => { const value=e.target.value; setLanguage(value); saveWebPreferences({ language:value }); }}><option value="ar">العربية</option><option value="en">English</option></select></label></div>
            <label className="font-size-setting"><span>حجم الخط</span><select value={fontSize} onChange={e=>{const value=e.target.value;setFontSize(value);saveWebPreferences({fontSize:value});}}><option value="normal">عادي</option><option value="large">كبير</option></select></label>
            <Toggle title="عرض أكثر اختصارًا" text="تقليل المسافات الداخلية لعرض معلومات أكثر في الشاشة." value={compact} onChange={(value) => { setCompact(value); saveWebPreferences({ compact: value }); }}/>
          </>}
        </section>
      </div>
    </div>
  );
}

function Toggle({ title, text, value, onChange }) {
  return <div className="settings-toggle-row"><div><strong>{title}</strong><p>{text}</p></div><button className={`toggle ${value ? 'on' : ''}`} onClick={() => onChange(!value)} aria-label={title}><span/></button></div>;
}
