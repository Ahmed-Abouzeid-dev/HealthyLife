import 'package:flutter/material.dart';

import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../widgets/app_page_header.dart';
import '../common/app_format.dart';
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
    watchAppPalette(context);
    return Scaffold(
      backgroundColor: appPalette.background,
      appBar: AppPageHeader(
        title: tr(context, 'healthTabTitle'),
        subtitle: tr(context, 'healthTabSubtitle'),
        onBack: onBack,
        showBack: onBack != null,
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _SectionCard(
                icon: Icons.bedtime_rounded,
                color: appPalette.purple,
                title: tr(context, 'healthSleepTitle'),
                value: tr(context, 'healthSleepValue'),
                detail: tr(context, 'healthSleepDetail'),
                onTap: () => _open(context, SleepHomeScreen()),
              ),
              const SizedBox(height: 10),
              _SectionCard(
                icon: Icons.science_rounded,
                color: appPalette.orange,
                title: tr(context, 'healthLabsTitle'),
                value: tr(context, 'healthLabsValue'),
                detail: tr(context, 'healthLabsDetail'),
                onTap: () => _open(context, LabReadingScreen()),
              ),
              const SizedBox(height: 10),
              _SectionCard(
                icon: Icons.monitor_heart_rounded,
                color: appPalette.waterBlue,
                title: tr(context, 'healthMeasurementsTitle'),
                value: appLtr('120/80 · 96'),
                detail: tr(context, 'healthMeasurementsDetail'),
                onTap: () => _open(context, MeasurementsScreen()),
              ),
              const SizedBox(height: 10),
              _SectionCard(
                icon: Icons.assignment_rounded,
                color: appPalette.purple,
                title: tr(context, 'healthHistoryTitle'),
                value: tr(context, 'healthHistoryValue'),
                detail: tr(context, 'healthHistoryDetail'),
                onTap: () => _open(context, MedicalHistoryScreen()),
              ),
              const SizedBox(height: 10),
              _SectionCard(
                icon: Icons.medication_rounded,
                color: appPalette.green,
                title: tr(context, 'healthMedsTitle'),
                value: tr(context, 'healthMedsValue'),
                detail: tr(context, 'healthMedsDetail'),
                onTap: () => _open(context, MedicationRemindersScreen()),
              ),
              const SizedBox(height: 10),
              _SectionCard(
                icon: Icons.local_pharmacy_rounded,
                color: appPalette.accent,
                title: tr(context, 'healthGuideTitle'),
                value: tr(context, 'healthGuideValue'),
                detail: tr(context, 'healthGuideDetail'),
                onTap: () => _open(context, DrugGuideScreen()),
              ),
              const SizedBox(height: 14),
              Container(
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
                        tr(context, 'healthSafetyNote'),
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
              ),
            ],
          ),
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
    watchAppPalette(context);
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
