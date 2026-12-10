const arabicInitials = {
  'أحمد': 'A', 'احمد': 'A', 'سارة': 'S', 'علي': 'A', 'محمد': 'M', 'حسن': 'H',
  'ليان': 'L', 'خالد': 'K', 'عمر': 'O', 'يوسف': 'Y', 'نور': 'N', 'ريم': 'R',
  'سامي': 'S', 'ياسر': 'Y', 'محمود': 'M', 'أمجد': 'A', 'امجد': 'A',
};

export function patientInitials(name, language = 'ar') {
  const parts = String(name || '').trim().split(/\s+/).filter(Boolean).slice(0, 2);
  if (language !== 'en') return parts.map((part) => part[0]).join('') || 'م';
  return parts.map((part) => {
    if (!/\p{Script=Arabic}/u.test(part)) return part[0].toUpperCase();
    return arabicInitials[part.replace(/[،,.]/g, '')] || 'P';
  }).join('') || 'P';
}
