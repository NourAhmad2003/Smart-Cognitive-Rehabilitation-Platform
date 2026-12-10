import 'package:flutter/material.dart';

import '../../services/app_state.dart';

import 'package:intl/intl.dart' as intl;

class DoctorReportPage extends StatelessWidget {
  const DoctorReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    final now = DateTime.now();
    final dateStr = intl.DateFormat('yyyy/MM/dd').format(now);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          state.tr('التقرير الطبي الرسمي', 'Official Medical Report'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share, size: 28),
            onPressed: () {
              // هنا يمكن إضافة مكتبة مشاركة الملفات أو تحويل الصفحة لـ PDF
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    state.tr(
                      'جاري تجهيز التقرير للمشاركة...',
                      'Preparing report for sharing...',
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.grey.shade300, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ترويسة التقرير (Header)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(13),
                    topRight: Radius.circular(13),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Icon(
                          Icons.medical_services,
                          color: Color(0xFF159A9C),
                          size: 40,
                        ),
                        Text(
                          state.tr(
                            'تقرير الحالة المعرفية',
                            'Cognitive Status Report',
                          ),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const Icon(
                          Icons.health_and_safety,
                          color: Color(0xFF159A9C),
                          size: 40,
                        ),
                      ],
                    ),
                    const Divider(height: 30),
                    _reportInfoRow(
                      context,
                      state.tr('اسم المريض:', 'Patient:'),
                      state.patientName,
                    ),
                    _reportInfoRow(
                      context,
                      state.tr('كود المريض:', 'Patient ID:'),
                      state.patientId,
                    ),
                    _reportInfoRow(
                      context,
                      state.tr('تاريخ التقرير:', 'Date:'),
                      dateStr,
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.tr(
                        'ملخص الأداء (آخر 6 أسابيع)',
                        'Performance Summary (Last 6 Weeks)',
                      ),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 15),

                    // إحصائيات عامة
                    _statBox(
                      context,
                      state.tr(
                        'إجمالي الجلسات المنجزة',
                        'Total Sessions Completed',
                      ),
                      '${state.completedExercisesCount} تمرين',
                      Icons.check_circle_outline,
                    ),
                    _statBox(
                      context,
                      state.tr('متوسط زمن الاستجابة', 'Avg Reaction Time'),
                      '${(state.totalTimeSpentMinutes * 60 / (state.completedExercisesCount == 0 ? 1 : state.completedExercisesCount)).toStringAsFixed(1)} ثانية',
                      Icons.timer_outlined,
                    ),

                    const SizedBox(height: 25),
                    Text(
                      state.tr(
                        'توزيع الدرجات حسب المجال المعرفي:',
                        'Score Distribution by Domain:',
                      ),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 15),

                    _reportScoreRow(
                      context,
                      state.tr('الذاكرة', 'Memory'),
                      state.memoryScore,
                    ),
                    _reportScoreRow(
                      context,
                      state.tr('الانتباه', 'Attention'),
                      state.attentionScore,
                    ),
                    _reportScoreRow(
                      context,
                      state.tr('سرعة الاستجابة', 'Reaction Speed'),
                      state.reactionScore,
                    ),
                    _reportScoreRow(
                      context,
                      state.tr('حل المشكلات', 'Problem Solving'),
                      state.problemSolvingScore,
                    ),
                    _reportScoreRow(
                      context,
                      state.tr('الإدراك البصري', 'Visual Perception'),
                      state.visualScore,
                    ),

                    const SizedBox(height: 22),
                    const Divider(),
                    const SizedBox(height: 10),
                    Text(
                      state.tr(
                        'ملاحظات الطبيب المختص:',
                        'Doctor\'s Clinical Notes:',
                      ),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      height: 76,
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        border: Border.all(
                            color:
                                Theme.of(context).colorScheme.outlineVariant),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          state.tr('لا توجد ملاحظات مضافة بعد.',
                              'No clinical notes have been added yet.'),
                          style: TextStyle(
                              color:
                                  Theme.of(context).textTheme.bodySmall?.color),
                        ),
                      ),
                    ),

                    const SizedBox(height: 40),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Column(
                          children: [
                            Text(state.tr('توقيع الطبيب', 'Doctor Signature')),
                            const SizedBox(height: 10),
                            Container(
                              width: 120,
                              height: 1,
                              color: Colors.black,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _reportInfoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).textTheme.bodySmall?.color,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statBox(
      BuildContext context, String label, String value, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF159A9C).withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF159A9C), size: 30),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                  fontSize: 15, color: Theme.of(context).colorScheme.onSurface),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: Color(0xFF159A9C),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reportScoreRow(BuildContext context, String domain, int score) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                domain,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '$score%',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: score / 100,
              minHeight: 10,
              backgroundColor:
                  Theme.of(context).colorScheme.surfaceContainerHighest,
              color: const Color(0xFF159A9C),
            ),
          ),
        ],
      ),
    );
  }
}
