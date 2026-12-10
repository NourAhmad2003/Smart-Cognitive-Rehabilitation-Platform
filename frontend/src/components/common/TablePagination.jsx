import { ChevronLeft, ChevronRight } from 'lucide-react';

export default function TablePagination({ page, pageCount, pageSize, onPage, onPageSize, language = 'ar', total }) {
  const en = language === 'en';
  return <div className="table-pagination">
    <label>{en ? 'Rows per page' : 'عدد الصفوف'}
      <select value={pageSize} onChange={e => onPageSize(Number(e.target.value))} aria-label={en ? 'Rows per page' : 'عدد الصفوف في الصفحة'}>
        {[10, 25, 50].map(n => <option key={n} value={n}>{n}</option>)}
      </select>
    </label>
    <span>{en ? `Page ${page} of ${pageCount} · ${total} rows` : `صفحة ${page} من ${pageCount} · ${total} صف`}</span>
    <div><button type="button" onClick={() => onPage(page - 1)} disabled={page <= 1} aria-label={en ? 'Previous page' : 'الصفحة السابقة'}><ChevronRight size={16}/></button>
      <button type="button" onClick={() => onPage(page + 1)} disabled={page >= pageCount} aria-label={en ? 'Next page' : 'الصفحة التالية'}><ChevronLeft size={16}/></button></div>
  </div>;
}
