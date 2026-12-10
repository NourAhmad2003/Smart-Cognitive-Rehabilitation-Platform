import 'package:flutter/material.dart';

import '../../services/app_state.dart';
import '../login/login_page.dart';
import 'doctor_report_page.dart';
import 'cognitive_profile_page.dart';
import 'doctor_plan_page.dart';
import 'personal_info_page.dart';
import 'settings_page.dart';
import 'contact_clinician_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;

        return Scaffold(
          appBar: AppBar(title: Text(state.tr('حسابي', 'My Profile'))),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 60,
                  backgroundColor: Color(0xFF159A9C),
                  child: Icon(Icons.person, size: 70, color: Colors.white),
                ),
                const SizedBox(height: 15),
                Text(
                  state.patientName,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${state.tr("كود المريض:", "Patient ID:")} ${state.patientId}',
                  style: TextStyle(
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 35),

                // خيارات الحساب
                _profileOption(
                  context: context,
                  icon: Icons.person_outline,
                  title: state.tr('الملف الشخصي', 'Personal Profile'),
                  subtitle: state.tr(
                    'بياناتك الشخصية والطبية ومعلومات الطوارئ',
                    'Personal, medical & emergency info',
                  ),
                  color: Theme.of(context).colorScheme.onSurface,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PersonalInfoPage()),
                  ),
                ),
                _profileOption(
                  context: context,
                  icon: Icons.medical_information_outlined,
                  title: state.tr(
                    'خطة الطبيب والتمارين',
                    'Doctor Plan & Exercises',
                  ),
                  subtitle: state.tr(
                    'التمارين والملاحظات التي أضافها طبيبك',
                    'Exercises and notes from your doctor',
                  ),
                  color: const Color(0xFF159A9C),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DoctorPlanPage()),
                  ),
                ),
                _profileOption(
                  context: context,
                  icon: Icons.support_agent_rounded,
                  title:
                      state.tr('التواصل مع المعالج', 'Contact the clinician'),
                  subtitle: state.tr(
                    'إرسال استفسار أو طلب موعد متابعة',
                    'Send a question or request a follow-up appointment',
                  ),
                  color: const Color(0xFF0B8A8E),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const ContactClinicianPage()),
                  ),
                ),
                _profileOption(
                  context: context,
                  icon: Icons.assignment_outlined,
                  title: state.tr(
                    'التقرير الطبي الرسمي',
                    'Official Medical Report',
                  ),
                  subtitle: state.tr(
                    'عرض التقرير للمشاركة مع الطبيب',
                    'View report to share with doctor',
                  ),
                  color: Colors.blue,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DoctorReportPage()),
                  ),
                ),
                _profileOption(
                  context: context,
                  icon: Icons.psychology_outlined,
                  title: state.tr('ملفي المعرفي', 'Cognitive Profile'),
                  subtitle: state.tr(
                    'تحليل مفصل لنقاط القوة والضعف',
                    'Detailed analysis of skills',
                  ),
                  color: const Color(0xFF159A9C),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CognitiveProfilePage(),
                    ),
                  ),
                ),
                _profileOption(
                  context: context,
                  icon: Icons.settings_outlined,
                  title: state.tr('الإعدادات', 'Settings'),
                  subtitle: state.tr(
                    'اللغة والتنبيهات والوضع الليلي',
                    'Language, alerts & dark mode',
                  ),
                  color: Colors.grey,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsPage()),
                  ),
                ),
                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      state.logout();
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginPage()),
                        (route) => false,
                      );
                    },
                    icon: const Icon(Icons.logout, color: Colors.red),
                    label: Text(
                      state.tr('تسجيل الخروج', 'Logout'),
                      style: TextStyle(color: Colors.red, fontSize: 20),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _profileOption({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: ListTile(
        onTap: onTap,
        tileColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 28),
        ),
        title: Text(
          title,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface),
        ),
        subtitle: Text(subtitle, style: TextStyle(fontSize: 15, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        trailing: Icon(Icons.arrow_forward_ios, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      ),
    );
  }
}
