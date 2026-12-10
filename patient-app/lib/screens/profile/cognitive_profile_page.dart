import 'package:flutter/material.dart';

import '../../services/app_state.dart';

class CognitiveProfilePage extends StatelessWidget {
  const CognitiveProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final recommendations = state.getAIRecommendations();

        return Scaffold(
          appBar: AppBar(
            title: Text(
              state.tr('ملفي المعرفي', 'Cognitive Profile'),
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(22),
              children: [
                // Clinician-approved training level.
                _buildAILevelCard(state),
                const SizedBox(height: 25),

                // 2. مضلع القدرات المعرفية (Cognitive Radar Map)
                _buildRadarCard(context, state),
                const SizedBox(height: 30),

                // Domains with lower exercise scores are shown for review.
                _buildInsightCard(
                  context: context,
                  title: state.tr(
                    'مجالات لمراجعتها مع المعالج',
                    'Domains to review with your therapist',
                  ),
                  icon: Icons.auto_awesome,
                  color: Colors.purple,
                  content: recommendations
                      .map(
                        (domain) => state.tr(
                          'كانت نتائج التمارين أقل في مجال: $domain',
                          'Exercise scores were lower in: ${state.localizeDomainName(domain)}',
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 20),

                // 4. نقاط القوة المكتشفة (AI Insight)
                _buildInsightCard(
                  context: context,
                  title: state.tr(
                    'نتائج مرتفعة في بعض المجالات',
                    'Detected Strengths',
                  ),
                  icon: Icons.star_rounded,
                  color: Colors.green,
                  content: _generateAIStrengths(state),
                ),
                const SizedBox(height: 30),

                // 5. التنبيه الطبي القانوني (Clinical Disclaimer) - المطلب الإلزامي
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          state.clinicalDisclaimer,
                          style: TextStyle(
                            fontSize: 14,
                            color:
                                Theme.of(context).textTheme.bodyMedium?.color,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAILevelCard(AppState state) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF159A9C), Color(0xFF123B66)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF159A9C).withOpacity(0.3),
            blurRadius: 12,
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.psychology, color: Colors.white, size: 55),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.tr(
                    'المستوى التدريبي الذي اعتمده المعالج',
                    'Therapist-approved training level',
                  ),
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
                Text(
                  '${state.tr("المستوى", "Level")} ${state.userLevel}',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              state.tr('خطة المعالج', 'Therapist plan'),
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRadarCard(BuildContext context, AppState state) {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15),
        ],
      ),
      child: Column(
        children: [
          Text(
            state.tr('خريطة القدرات المعرفية', 'Cognitive Abilities Map'),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 25),
          SizedBox(
            height: 200,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.hexagon_outlined,
                  size: 180,
                  color: Colors.grey.shade200,
                ),
                Icon(
                  Icons.hub,
                  size: 120,
                  color: const Color(0xFF159A9C).withOpacity(0.2),
                ),
                _positionSkill(
                  context,
                  state.tr('الذاكرة', 'Mem'),
                  state.memoryScore,
                  Alignment.topCenter,
                ),
                _positionSkill(
                  context,
                  state.tr('الانتباه', 'Att'),
                  state.attentionScore,
                  Alignment.topRight,
                ),
                _positionSkill(
                  context,
                  state.tr('السرعة', 'Spd'),
                  state.reactionScore,
                  Alignment.bottomRight,
                ),
                _positionSkill(
                  context,
                  state.tr('الحل', 'Slv'),
                  state.problemSolvingScore,
                  Alignment.bottomLeft,
                ),
                _positionSkill(
                  context,
                  state.tr('الإدراك', 'Vis'),
                  state.visualScore,
                  Alignment.topLeft,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _positionSkill(
      BuildContext context, String label, int score, Alignment align) {
    return Align(
      alignment: align,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$score%',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF159A9C),
              fontSize: 16,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).textTheme.bodySmall?.color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightCard({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Color color,
    required List<String> content,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: color.withOpacity(0.2), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          if (content.isEmpty)
            Text(
              AppState.instance.tr(
                'أكمل بعض التمارين لعرض ملخص الأداء.',
                'Complete exercises to see a performance summary.',
              ),
              style: TextStyle(
                  fontSize: 15,
                  color: Theme.of(context).textTheme.bodyMedium?.color),
            )
          else
            ...content.map(
              (text) => Padding(
                padding: const EdgeInsets.only(bottom: 10.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '• ',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        text,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.4,
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<String> _generateAIStrengths(AppState state) {
    List<String> s = [];
    if (state.memoryScore >= 75)
      s.add(
        state.tr(
          'سجلت نتائج مرتفعة في تمارين الذاكرة.',
          'You recorded strong scores in memory exercises.',
        ),
      );
    if (state.visualScore >= 75)
      s.add(
        state.tr(
          'سجلت نتائج مرتفعة في تمارين الإدراك البصري.',
          'You recorded strong scores in visual perception exercises.',
        ),
      );
    if (state.reactionScore >= 75)
      s.add(
        state.tr(
          'سجلت نتائج مرتفعة في تمارين سرعة الاستجابة.',
          'You recorded strong scores in reaction exercises.',
        ),
      );
    if (s.isEmpty && state.completedExercisesCount > 0)
      s.add(
        state.tr(
          'أداء مستقر في جميع المهارات المعرفية.',
          'Stable performance across all cognitive skills.',
        ),
      );
    return s;
  }
}
