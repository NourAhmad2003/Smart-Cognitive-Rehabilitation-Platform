import { useEffect, useMemo, useState } from 'react';
import { ChevronLeft, Filter, Plus, Search, UserRound } from 'lucide-react';
import { useLocation, useNavigate } from 'react-router-dom';
import { createPatient, getPatients } from '../../services/dashboardApi';
import { useWebLanguage } from '../../services/preferences';
import TablePagination from '../../components/common/TablePagination';

const filters = ['الكل', 'مستقر', 'يحتاج متابعة', 'يحتاج مراجعة'];
export default function Patients() {
  const language=useWebLanguage();
  const [patients,setPatients]=useState([]); const [query,setQuery]=useState(()=>new URLSearchParams(window.location.search).get('search')||''); const [filter,setFilter]=useState('الكل'); const [from,setFrom]=useState(''),[to,setTo]=useState(''),[page,setPage]=useState(1),[pageSize,setPageSize]=useState(10);
  const [loading,setLoading]=useState(true); const [error,setError]=useState(''); const [adding,setAdding]=useState(false); const [saving,setSaving]=useState(false);
  const navigate=useNavigate();
  const location=useLocation(); const [notice,setNotice]=useState(location.state?.notice||'');
  useEffect(()=>{if(!notice)return;const timer=window.setTimeout(()=>setNotice(''),3500);return()=>window.clearTimeout(timer);},[notice]);
  const load=()=>{setLoading(true);getPatients().then(r=>setPatients(r.items)).catch(e=>setError(e.message)).finally(()=>setLoading(false));};
  useEffect(load,[]);
  const filtered=useMemo(()=>patients.filter(p=>(filter==='الكل'||p.status===filter)&&`${p.name} ${p.condition} ${p.patientCode} ${p.lastSession||''}`.toLowerCase().includes(query.trim().toLowerCase())&&(!from||(p.lastSession&&new Date(p.lastSession)>=new Date(`${from}T00:00:00`)))&&(!to||(p.lastSession&&new Date(p.lastSession)<=new Date(`${to}T23:59:59`)))),[patients,query,filter,from,to]);
  useEffect(()=>setPage(1),[query,filter,from,to,pageSize]);
  const pageCount=Math.max(1,Math.ceil(filtered.length/pageSize)); const visible=filtered.slice((page-1)*pageSize,page*pageSize);
  async function submit(e){e.preventDefault();setSaving(true);setError('');const d=new FormData(e.currentTarget);try{await createPatient({name:d.get('name'),age:d.get('age')?Number(d.get('age')):null,condition:d.get('condition'),diagnosis:d.get('condition'),level:d.get('level'),assignedDomains:[]});setAdding(false);load();}catch(err){setError(err.message);}finally{setSaving(false);}}
  const counts=filters.slice(1).map(s=>patients.filter(p=>p.status===s).length);
  return <div className="patients-page">
    <div className="page-intro patients-intro"><div><div className="breadcrumb">الرئيسية <ChevronLeft size={13}/> المرضى</div><h1>المرضى</h1><p>إدارة ومتابعة حالات المرضى وبرامج التأهيل المعرفي.</p></div><button className="primary-button" onClick={()=>setAdding(v=>!v)}><Plus size={17}/> إضافة مريض</button></div>
    {error&&<div className="error-banner" role="alert">{error}</div>}
    {notice&&<div className="success-banner" role="status">{notice}<button type="button" onClick={()=>setNotice('')} aria-label="Dismiss">×</button></div>}
    <div className="patient-stats"><div><span>إجمالي المرضى</span><strong>{patients.length}</strong><small>حالة مسجلة</small></div>{filters.slice(1).map((s,i)=><div key={s}><span>{s}</span><strong>{counts[i]}</strong><small>حسب الحالة الحالية</small></div>)}</div>
    {adding&&<form className="panel patient-create-form" onSubmit={submit}><h3>إضافة مريض</h3><label>الاسم<input name="name" required minLength="2"/></label><label>العمر<input name="age" type="number" min="1" max="120"/></label><label>الحالة / التشخيص<input name="condition" defaultValue={language === 'en' ? 'Cognitive rehabilitation' : 'تأهيل معرفي'} required/></label><label>المستوى<select name="level"><option>مبتدئ</option><option>متوسط</option><option>متقدم</option></select></label><button className="primary-button" disabled={saving}>{saving?'جارٍ الحفظ…':'حفظ المريض'}</button><button type="button" className="secondary-button" onClick={()=>setAdding(false)}>إلغاء</button></form>}
    <section className="panel patients-panel"><div className="patients-toolbar"><div className="search-box"><Search size={18}/><input value={query} onChange={e=>setQuery(e.target.value)} placeholder={language==='en'?'Search name, status, ID, or date…':'ابحث عن الاسم أو الحالة أو الرقم…'}/></div><label className="date-filter">{language==='en'?'From':'من'}<input type="date" value={from} onChange={e=>setFrom(e.target.value)}/></label><label className="date-filter">{language==='en'?'To':'إلى'}<input type="date" value={to} onChange={e=>setTo(e.target.value)}/></label><button className="secondary-button" onClick={()=>{setQuery('');setFilter('الكل');setFrom('');setTo('');}}>{language==='en'?'Clear filters':'مسح الفلاتر'}</button><div className="filter-box"><Filter size={16}/> <span>التصفية</span></div></div><div className="filter-tabs">{filters.map(item=><button key={item} className={filter===item?'active':''} onClick={()=>setFilter(item)}>{item}</button>)}</div>
      {loading?<div className="empty-state">جارٍ تحميل المرضى…</div>:<div className="patients-table-wrap"><table className="patients-table"><thead><tr><th>المريض</th><th>العمر</th><th>الحالة / التشخيص</th><th>المستوى</th><th>التقدم</th><th>آخر جلسة</th><th>الحالة</th></tr></thead><tbody>{visible.map(p=><tr key={p.id} onClick={()=>navigate(`/therapist/patients/${p.id}`)} className="clickable-row"><td><div className="patient-cell"><div className="patient-avatar"><UserRound size={17}/></div><div><strong>{p.name}</strong><small>#{p.id} · {p.patientCode}</small></div></div></td><td>{p.age?(language==='en'?`${p.age} years`:`${p.age} سنة`):'—'}</td><td>{p.condition}</td><td><span className="level-pill">{p.level}</span></td><td><div className="progress-cell"><div className="progress-track"><span style={{width:`${p.progress}%`}}/></div><b>{p.progress}%</b></div></td><td>{p.lastSession?new Date(p.lastSession).toLocaleString(language,{dateStyle:'medium',timeStyle:'short'}):'—'}</td><td><span className={`patient-status ${p.status==='مستقر'?'stable':p.status==='يحتاج متابعة'?'follow':'review'}`}>{p.status}</span></td></tr>)}</tbody></table>{!filtered.length&&<div className="empty-state">{loading?'جارٍ التحميل…':'لا توجد نتائج مطابقة.'}</div>}</div>}
      <div className="table-footer"><TablePagination page={Math.min(page,pageCount)} pageCount={pageCount} pageSize={pageSize} onPage={setPage} onPageSize={setPageSize} language={language} total={filtered.length}/><button className="text-button" onClick={load}>تحديث البيانات</button></div></section>
  </div>;
}
