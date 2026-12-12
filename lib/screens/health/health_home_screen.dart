import 'package:flutter/material.dart';

import '../../app/app_palette.dart';
import '../sleep/sleep_home_screen.dart';
import 'health_screens.dart';

/// Health tab for HealthyLife. Mirrors the web app's /medical page: sleep,
/// lab reading, measurement tracking, medical history, medication reminders
/// and the drug guide. The parent app owns the bottom navigation; [onBack]
/// should select the app's Home tab.
class HealthHomeScreen extends StatelessWidget {
  const HealthHomeScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final bool isArabic = Localizations.localeOf(context).languageCode == 'ar';
    String t(String en, String ar) => isArabic ? ar : en;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        t('Health', 'صحة'),
                        style: TextStyle(
                          color: appPalette.text,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        t(
                          'Sleep, labs, measurements and medications',
                          'النوم والتحاليل والقياسات والأدوية',
                        ),
                        style: TextStyle(
                          color: appPalette.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onBack != null)
                  IconButton(
                    onPressed: onBack,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.arrow_back_rounded,
                      size: 22,
                      color: appPalette.muted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            _SectionCard(
              icon: Icons.bedtime_rounded,
              color: appPalette.purple,
              title: t('Sleep', 'النوم'),
              value: t('7 h 20 m', '7 ساعات و20 دقيقة'),
              detail: t('Sleep goal: 8 h', 'هدف النوم: 8 ساعات'),
              onTap: () => _open(context, SleepHomeScreen()),
            ),
            const SizedBox(height: 10),
            _SectionCard(
              icon: Icons.science_rounded,
              color: appPalette.orange,
              title: t('Lab reading', 'قراءة التحاليل'),
              value: t('Image or numbers', 'صورة أو أرقام'),
              detail: t(
                'Read every result with its range',
                'اقرأ كل تحليل بمداه وشرحه',
              ),
              onTap: () => _open(context, const LabReadingScreen()),
            ),
            const SizedBox(height: 10),
            _SectionCard(
              icon: Icons.monitor_heart_rounded,
              color: appPalette.waterBlue,
              title: t('Measurements', 'متابعة القياسات'),
              value: '120/80 · 96',
              detail: t(
                'Blood pressure, sugar and weight',
                'الضغط والسكر والوزن',
              ),
              onTap: () => _open(context, const MeasurementsScreen()),
            ),
            const SizedBox(height: 10),
            _SectionCard(
              icon: Icons.assignment_rounded,
              color: appPalette.purple,
              title: t('Medical history', 'التاريخ المرضي'),
              value: t('4 groups', '4 مجموعات'),
              detail: t(
                'Allergies, chronic, surgeries, family',
                'حساسية، مزمنة، عمليات، تاريخ عائلي',
              ),
              onTap: () => _open(context, const MedicalHistoryScreen()),
            ),
            const SizedBox(height: 10),
            _SectionCard(
              icon: Icons.medication_rounded,
              color: appPalette.green,
              title: t('Medication reminders', 'تذكير الأدوية'),
              value: t('3 medications', '3 أدوية'),
              detail: t(
                'A reminder for every dose',
                'تذكير لكل جرعة في موعدها',
              ),
              onTap: () => _open(context, const MedicationRemindersScreen()),
            ),
            const SizedBox(height: 10),
            _SectionCard(
              icon: Icons.local_pharmacy_rounded,
              color: appPalette.accent,
              title: t('Drug guide', 'دليل الدواء'),
              value: t('Search by symptom', 'ابحث بالعرض'),
              detail: t(
                'Over-the-counter options and warnings',
                'خيارات بدون وصفة وتحذيرات',
              ),
              onTap: () => _open(context, const DrugGuideScreen()),
            ),
            const SizedBox(height: 14),
            _Note(text: t(
              'This is not a diagnosis. Your doctor decides.',
              'هذا ليس تشخيصًا، والطبيب هو من يقرر.',
            )),
          ],
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: appPalette.tintBlue,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.shield_outlined,
            size: 16,
            color: appPalette.accent,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: appPalette.accent,
                fontSize: 11,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: appPalette.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: appPalette.border),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: appPalette.shadow,
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: appPalette.tint(color),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 22, color: color),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: appPalette.text,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: appPalette.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: appPalette.muted,
                        fontSize: 11,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                color: appPalette.chevron,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
