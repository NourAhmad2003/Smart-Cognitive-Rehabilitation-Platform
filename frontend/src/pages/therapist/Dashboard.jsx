import { useCallback, useEffect, useState } from 'react';
import { Activity, CalendarDays, TrendingUp, Users } from 'lucide-react';
import StatCard from '../../components/dashboard/StatCard';
import PerformanceChart from '../../components/dashboard/PerformanceChart';
import PatientStatusChart from '../../components/dashboard/PatientStatusChart';
import TodaySessions from '../../components/dashboard/TodaySessions';
import AIRecommendations from '../../components/dashboard/AIRecommendations';
import { getTherapistDashboard } from '../../services/dashboardApi';
import { useWebLanguage } from '../../services/preferences';

function formatCount(value, language) {
  const number = Number(value);
  return Number.isFinite(number) ? new Intl.NumberFormat(language).format(number) : '—';
}

function formatPercentage(value, language) {
  const number = Number(value);
  if (!Number.isFinite(number)) return '—';
  return (number > 0 ? '+' : '') + formatCount(number, language) + '%';
}

export default function Dashboard() {
  const language = useWebLanguage();
  const [dashboard, setDashboard] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  const loadDashboard = useCallback(async () => {
    setLoading(true);
    setError('');

    try {
      const response = await getTherapistDashboard();
      if (!response || typeof response !== 'object') {
        throw new Error('استجابة الخادم غير صالحة');
      }
      setDashboard(response);
    } catch (requestError) {
      setError(requestError.message || 'تعذر تحميل بيانات لوحة التحكم');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadDashboard();
  }, [loadDashboard]);

  const stats = dashboard?.stats || {};
  const patientStatus = dashboard?.patientStatus || {};
  const sessions = Array.isArray(dashboard?.todaySessions) ? dashboard.todaySessions : [];
  const recommendations = Array.isArray(dashboard?.aiRecommendations) ? dashboard.aiRecommendations : [];
  const performanceTrend = Array.isArray(dashboard?.performanceTrend) ? dashboard.performanceTrend : [];

  return (
    <div className="dashboard-page">
      <div className="page-intro">
        <div>
          <h1>لوحة التحكم الرئيسية</h1>
          <p>نظرة عامة على المرضى والجلسات وأداء التأهيل.</p>
        </div>
        <div className="date-badge">
          {new Intl.DateTimeFormat(language, { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }).format(new Date())}
        </div>
      </div>

      {loading && <div className="dashboard-feedback" role="status">جاري تحميل بيانات لوحة التحكم...</div>}
      {error && (
        <div className="dashboard-feedback error" role="alert">
          <span>{error}</span>
          <button className="dashboard-retry" onClick={loadDashboard}>إعادة المحاولة</button>
        </div>
      )}

      <div className="stats-grid">
        <StatCard icon={Users} label="إجمالي المرضى" value={loading ? '…' : formatCount(stats.totalPatients, language)} hint="إجمالي المرضى المسجلين" tone="blue" />
        <StatCard icon={CalendarDays} label="جلسات اليوم" value={loading ? '…' : formatCount(stats.todaySessions, language)} hint="إجمالي الجلسات المجدولة اليوم" tone="teal" />
        <StatCard icon={Activity} label="يحتاجون متابعة" value={loading ? '…' : formatCount(stats.needsReview, language)} hint="حالات تحتاج مراجعة المعالج" tone="red" />
        <StatCard icon={TrendingUp} label="متوسط التحسن" value={loading ? '…' : formatPercentage(stats.averageImprovement, language)} hint="متوسط التحسن المسجل" tone="green" />
      </div>

      <div className="dashboard-grid dashboard-grid-top">
        <PerformanceChart data={performanceTrend} loading={loading} />
        <PatientStatusChart patientStatus={patientStatus} totalPatients={stats.totalPatients} loading={loading} />
      </div>
      <div className="dashboard-grid dashboard-grid-bottom">
        <TodaySessions sessions={sessions} loading={loading} />
        <AIRecommendations recommendations={recommendations} loading={loading} />
      </div>
    </div>
  );
}
