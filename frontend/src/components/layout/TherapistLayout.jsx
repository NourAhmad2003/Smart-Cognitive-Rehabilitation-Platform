import { ChevronUp } from 'lucide-react';
import { Outlet } from 'react-router-dom';
import { useEffect, useState } from 'react';
import Sidebar from './Sidebar';
import Header from './Header';
import { applyWebPreferences } from '../../services/preferences';
import { useWebLanguage } from '../../services/preferences';

export default function TherapistLayout() {
  const [open, setOpen] = useState(false);
  const [showScrollTop, setShowScrollTop] = useState(false);
  const language = useWebLanguage();
  useEffect(() => { applyWebPreferences(); }, []);
  useEffect(() => {
    const updateScrollButton = () => setShowScrollTop(window.scrollY > 220);
    updateScrollButton();
    window.addEventListener('scroll', updateScrollButton, { passive: true });
    return () => window.removeEventListener('scroll', updateScrollButton);
  }, []);
  const scrollToTop = () => window.scrollTo({ top: 0, behavior: window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' });
  return <div className="app-shell"><Sidebar open={open} onClose={() => setOpen(false)}/><div className="main-shell"><Header onMenuClick={() => setOpen(true)}/><main className="page-content"><Outlet/></main></div>{showScrollTop&&<button className="scroll-top-button" onClick={scrollToTop} aria-label={language==='en'?'Back to top':'العودة إلى أعلى الصفحة'} title={language==='en'?'Back to top':'العودة إلى أعلى الصفحة'}><ChevronUp size={21}/></button>}</div>;
}
