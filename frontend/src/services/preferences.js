import { applyDocumentLanguage } from './webTranslations';
import { useEffect, useState } from 'react';

let translationObserver;

export function getWebPreferences() {
  return {
    theme: localStorage.getItem('therapist-theme') || 'light',
    language: localStorage.getItem('therapist-language') || 'ar',
    compact: localStorage.getItem('therapist-compact') === 'true',
    fontSize: localStorage.getItem('therapist-font-size') || 'normal',
  };
}

export function useWebLanguage() {
  const [language, setLanguage] = useState(() => getWebPreferences().language);
  useEffect(() => {
    const update = () => setLanguage(getWebPreferences().language);
    window.addEventListener('therapist-preferences-change', update);
    return () => window.removeEventListener('therapist-preferences-change', update);
  }, []);
  return language;
}

export function applyWebPreferences() {
  const { theme, language } = getWebPreferences();
  document.body.dataset.theme = theme;
  document.body.dataset.compact = String(getWebPreferences().compact);
  document.body.dataset.fontSize = getWebPreferences().fontSize;
  document.documentElement.lang = language;
  document.documentElement.dir = language === 'ar' ? 'rtl' : 'ltr';
  document.title = language === 'ar' ? 'منصة التأهيل المعرفي' : 'Cognitive Rehabilitation Platform';
  applyDocumentLanguage(language);
  if (!translationObserver) {
    const root = document.getElementById('root');
    if (root) {
      translationObserver = new MutationObserver(() => applyDocumentLanguage(getWebPreferences().language));
      translationObserver.observe(root, { subtree: true, childList: true, characterData: true, attributes: true, attributeFilter: ['placeholder', 'title', 'aria-label'] });
    }
  }
  window.dispatchEvent(new Event('therapist-preferences-change'));
}

export function saveWebPreferences(patch) {
  if (patch.theme) localStorage.setItem('therapist-theme', patch.theme);
  if (patch.language) localStorage.setItem('therapist-language', patch.language);
  if (typeof patch.compact === 'boolean') localStorage.setItem('therapist-compact', String(patch.compact));
  if (patch.fontSize === 'normal' || patch.fontSize === 'large') localStorage.setItem('therapist-font-size', patch.fontSize);
  applyWebPreferences();
  return getWebPreferences();
}
