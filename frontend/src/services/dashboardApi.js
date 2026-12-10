const API_URL = import.meta.env.VITE_API_URL || 'http://localhost:8000/api';
export async function api(path, options = {}) {
  const response = await fetch(`${API_URL}${path}`, {
    ...options,
    headers: { ...(options.body ? { 'Content-Type': 'application/json' } : {}), ...options.headers },
    body: options.body && typeof options.body !== 'string' ? JSON.stringify(options.body) : options.body,
  });
  if (!response.ok) {
    let message = 'تعذر تنفيذ الطلب';
    try { message = (await response.json()).detail || message; } catch { /* keep fallback */ }
    throw new Error(message);
  }
  if (response.status === 204) return null;
  return response.json();
}
export const getTherapistDashboard = () => api('/therapist/dashboard');
export const getPatients = (q = '', status = '') => api(`/therapist/patients?q=${encodeURIComponent(q)}&status=${encodeURIComponent(status)}`);
export const createPatient = (body) => api('/therapist/patients', { method: 'POST', body });
export const getPatient = (id) => api(`/therapist/patients/${id}`);
export const deletePatient = (id) => api(`/therapist/patients/${id}`, { method: 'DELETE' });
export const getExercises = (domain = '', q = '') => api(`/therapist/exercises?domain=${encodeURIComponent(domain)}&q=${encodeURIComponent(q)}`);
export const assignExercise = (patientId, exerciseId) => api(`/therapist/patients/${patientId}/plan/exercises/${exerciseId}`, { method: 'POST' });
export const removeExercise = (patientId, exerciseId) => api(`/therapist/patients/${patientId}/plan/exercises/${exerciseId}`, { method: 'DELETE' });
export const getSessions = (q = '') => api(`/therapist/sessions?q=${encodeURIComponent(q)}`);
export const createSession = (body) => api('/therapist/sessions', { method: 'POST', body });
export const cancelSession = (id) => api(`/therapist/sessions/${id}/cancel`, { method: 'PATCH' });
export const getAssessments = (q = '') => api(`/therapist/assessments?q=${encodeURIComponent(q)}`);
export const createAssessment = (body) => api('/therapist/assessments', { method: 'POST', body });
export const approvePatientPlan = (patientId, body) => api(`/therapist/patients/${patientId}/plan/approve`, { method: 'PUT', body });
export const getNotifications = () => api('/therapist/notifications');
export const markRead = (id) => api(`/therapist/notifications/${id}/read`, { method: 'PATCH' });
export const markAllRead = () => api('/therapist/notifications/read-all', { method: 'PATCH' });
export const replyToPatient = (id, message) => api(`/therapist/notifications/${id}/reply`, { method: 'POST', body: { message } });
export const getSettings = () => api('/therapist/settings');
export const saveSettings = (body) => api('/therapist/settings', { method: 'PUT', body });
