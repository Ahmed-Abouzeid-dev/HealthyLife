import 'package:flutter/material.dart';

import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';

/// Inner screens of the Health tab, built to match the web app's /medical
/// page: lab reading, measurement tracking, medical history, medication
/// reminders and the drug guide. They share one set of cards so the whole tab
/// keeps the app's big-card language.

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: appPalette.text,
        fontSize: 16.5,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children, this.padding = 14});

  final List<Widget> children;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: appPalette.surface,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: appPalette.surface,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                color: appPalette.border,
                indent: 14,
                endIndent: 14,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: ElevatedButton.icon(
        onPressed: () {},
        icon: Icon(icon, size: 19),
        label: Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: appPalette.primary,
          foregroundColor: appPalette.onPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

class _GhostButton extends StatelessWidget {
  const _GhostButton({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: OutlinedButton.icon(
        onPressed: () {},
        icon: Icon(icon, size: 18),
        label: Text(
          label,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: appPalette.accent,
          side: BorderSide(color: appPalette.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        text,
        style: TextStyle(
          color: appPalette.text,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Input extends StatelessWidget {
  const _Input({
    required this.value,
    this.muted = false,
    this.trailing,
    this.height = 48,
  });

  final String value;
  final bool muted;
  final IconData? trailing;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: BoxDecoration(
        color: appPalette.fieldFill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: appPalette.border),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: muted ? appPalette.muted : appPalette.text,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (trailing != null)
            Icon(trailing, size: 20, color: appPalette.chevron),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, this.selected = false, this.icon});

  final String label;
  final bool selected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? appPalette.tintBlue : appPalette.surface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected ? appPalette.accent : appPalette.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(
                icon,
                size: 15,
                color: selected ? appPalette.accent : appPalette.muted,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? appPalette.accent : appPalette.text,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
  }
}

class _Segmented extends StatelessWidget {
  const _Segmented({required this.options, required this.selected});

  final List<String> options;
  final int selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: appPalette.fieldFill,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: appPalette.border),
      ),
      child: Row(
        children: <Widget>[
          for (int i = 0; i < options.length; i++)
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: i == selected ? appPalette.surface : null,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: i == selected
                      ? <BoxShadow>[
                          BoxShadow(
                            color: appPalette.shadow,
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  options[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: i == selected
                        ? appPalette.accent
                        : appPalette.muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: appPalette.tint(color),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.color,
    required this.title,
    required this.detail,
    this.badge,
    this.badgeColor,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String detail;
  final String? badge;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: appPalette.tint(color),
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(width: 10),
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
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  maxLines: 2,
                  style: TextStyle(
                    color: appPalette.muted,
                    fontSize: 11,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          if (badge != null) ...<Widget>[
            const SizedBox(width: 8),
            _Badge(label: badge!, color: badgeColor ?? appPalette.green),
          ],
        ],
      ),
    );
  }
}


class _Note extends StatelessWidget {
  const _Note({required this.text, this.icon = Icons.shield_outlined});

  final String text;
  final IconData icon;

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
          Icon(icon, size: 16, color: appPalette.accent),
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


/// Loading / empty / error presentation shared by the health sections.
enum HealthLoadState { loading, ready, empty, error }

class HealthStateCard extends StatelessWidget {
  const HealthStateCard({
    super.key,
    required this.state,
    this.message,
    this.onRetry,
  });

  final HealthLoadState state;
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (state == HealthLoadState.ready) return const SizedBox.shrink();

    final bool loading = state == HealthLoadState.loading;
    final bool error = state == HealthLoadState.error;
    final Color color = error ? appPalette.red : appPalette.muted;
    final String text = message ??
        (loading
            ? 'جارٍ التحميل…'
            : error
            ? 'تعذّر تحميل البيانات.'
            : 'لا توجد بيانات بعد.');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      decoration: BoxDecoration(
        color: appPalette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: appPalette.border),
      ),
      child: Column(
        children: <Widget>[
          if (loading)
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: appPalette.accent,
              ),
            )
          else
            Icon(
              error ? Icons.error_outline_rounded : Icons.inbox_rounded,
              size: 24,
              color: color,
            ),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: error ? appPalette.red : appPalette.muted,
              fontSize: 12,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (error && onRetry != null) ...<Widget>[
            const SizedBox(height: 10),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: appPalette.accent,
              ),
              child: const Text('حاول مرة أخرى'),
            ),
          ],
        ],
      ),
    );
  }
}

Widget _page(
  BuildContext context,
  String title,
  String subtitle,
  List<Widget> children,
) {
  return Scaffold(
    backgroundColor: appPalette.background,
    appBar: AppPageHeader(title: title, subtitle: subtitle),
    body: SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// 1. Lab reading
// ---------------------------------------------------------------------------

/// One row of a lab result. The summary above the list is counted from these
/// entries so the two can never disagree.
class _LabResult {
  const _LabResult({
    required this.title,
    required this.detail,
    required this.status,
  });

  final String title;
  final String detail;
  final String status;

  Color get color => switch (status) {
    'طبيعي' => appPalette.green,
    'منخفض' => appPalette.warning,
    _ => appPalette.warning,
  };
}

const List<_LabResult> _demoLabResults = <_LabResult>[
  _LabResult(
    title: 'سكر صائم · 104 ملغ/دسل',
    detail: 'المدى 70-99 · أعلى قليلاً من المدى، يُعاد القياس صائمًا.',
    status: 'يحتاج متابعة',
  ),
  _LabResult(
    title: 'فيتامين د · 22 نانوغرام/مل',
    detail: 'المدى 30-100 · منخفض ويحتاج تعويضًا ومتابعة.',
    status: 'منخفض',
  ),
  _LabResult(
    title: 'كوليسترول كلي · 172 ملغ/دسل',
    detail: 'المدى أقل من 200 · داخل المدى.',
    status: 'طبيعي',
  ),
  _LabResult(
    title: 'هيموغلوبين · 14.2 غ/دسل',
    detail: 'المدى 13-17 · داخل المدى.',
    status: 'طبيعي',
  ),
];

class LabReadingScreen extends StatelessWidget {
  const LabReadingScreen({super.key, this.state = HealthLoadState.ready});

  final HealthLoadState state;

  String _summaryLine() {
    final int total = _demoLabResults.length;
    final int normal = _demoLabResults
        .where((_LabResult r) => r.status == 'طبيعي')
        .length;
    final int low = _demoLabResults
        .where((_LabResult r) => r.status == 'منخفض')
        .length;
    final int follow = _demoLabResults
        .where((_LabResult r) => r.status == 'يحتاج متابعة')
        .length;
    final List<String> parts = <String>['$normal داخل المدى الطبيعي'];
    if (low > 0) parts.add('$low منخفض');
    if (follow > 0) parts.add('$follow يحتاج متابعة');
    return '$total تحاليل: ${parts.join(' · ')}.';
  }

  @override
  Widget build(BuildContext context) {
    return _page(context, 'قراءة التحاليل', 'ارفع صورة أو اكتب الأرقام', <Widget>[
      const _Segmented(options: <String>['رفع ملف', 'كتابة الأرقام'], selected: 0),
      const SizedBox(height: 12),
      _Card(
        padding: 12,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: appPalette.tint(appPalette.orange),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.picture_as_pdf_rounded,
                  size: 20,
                  color: appPalette.orange,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'تحاليل-نوفمبر.pdf',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: appPalette.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '1.2 ميجا · PDF',
                      style: TextStyle(
                        color: appPalette.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {},
                style: TextButton.styleFrom(
                  foregroundColor: appPalette.accent,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 32),
                ),
                child: const Text(
                  'استبدال',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
              TextButton(
                onPressed: () {},
                style: TextButton.styleFrom(
                  foregroundColor: appPalette.red,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 32),
                ),
                child: const Text(
                  'إزالة',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ],
      ),
      const SizedBox(height: 12),
      const _PrimaryButton(label: 'اقرأ النتيجة', icon: Icons.auto_awesome_rounded),
      const SizedBox(height: 10),
      const _Note(
        text: 'يُقرأ النص ولا تُحفظ الصورة.',
        icon: Icons.lock_outline_rounded,
      ),
      const SizedBox(height: 18),
      const _SectionTitle('الملخص'),
      const SizedBox(height: 10),
      _Card(
        children: <Widget>[
          Text(
            _summaryLine(),
            style: TextStyle(
              color: appPalette.text,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
        ],
      ),
      const SizedBox(height: 18),
      const _SectionTitle('نتائج التحليل'),
      const SizedBox(height: 10),
      if (state != HealthLoadState.ready)
        HealthStateCard(state: state, onRetry: () {}, message: state == HealthLoadState.empty
            ? 'لم تُقرأ نتيجة بعد.'
            : null)
      else
      _Sheet(
        children: <Widget>[
          for (final _LabResult result in _demoLabResults)
            _Row(
              icon: Icons.science_rounded,
              color: result.color,
              title: result.title,
              detail: result.detail,
              badge: result.status,
              badgeColor: result.color,
            ),
        ],
      ),
      const SizedBox(height: 18),
      const _SectionTitle('الخطوات الجاية'),
      const SizedBox(height: 10),
      _Card(
        children: <Widget>[
          _Bullet('أعد قياس السكر صائمًا مرة أخرى خلال أسبوع.'),
          const SizedBox(height: 7),
          _Bullet('ابدأ تعويض فيتامين د حسب وصف الطبيب.'),
          const SizedBox(height: 7),
          _Bullet('راجع الطبيب بالنتائج لو الأعراض استمرت.'),
        ],
      ),
      const SizedBox(height: 10),
      const _Note(text: 'هذا ليس تشخيصًا، والطبيب هو من يقرر.'),
    ]);
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: appPalette.accent,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: appPalette.text,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 2. Measurements
// ---------------------------------------------------------------------------

class MeasurementsScreen extends StatelessWidget {
  const MeasurementsScreen({super.key, this.state = HealthLoadState.ready});

  final HealthLoadState state;

  @override
  Widget build(BuildContext context) {
    return _page(context, 'متابعة القياسات', 'ضغط، سكر، وزن', <Widget>[
      Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: appPalette.tintBlue,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: appPalette.border),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.notifications_active_rounded,
              size: 20,
              color: appPalette.accent,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'تسجيل اليوم ناقص',
                    style: TextStyle(
                      color: appPalette.accent,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'لم تسجّل قياس السكر اليوم',
                    style: TextStyle(
                      color: appPalette.accent,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: appPalette.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'ذكّرني يوميًا',
                style: TextStyle(
                  color: appPalette.accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _Card(
        children: <Widget>[
          const _Label('النوع'),
          const _Segmented(
            options: <String>['ضغط', 'سكر', 'وزن'],
            selected: 0,
          ),
          const SizedBox(height: 12),
          const _Label('التاريخ'),
          const _Input(
            value: 'اليوم · 12 ديسمبر 2026',
            trailing: Icons.calendar_month_rounded,
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const <Widget>[
                    _Label('الانقباضي'),
                    _Input(value: '120', trailing: null),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const <Widget>[
                    _Label('الانبساطي'),
                    _Input(value: '80', trailing: null),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          const _PrimaryButton(label: 'حفظ القياس', icon: Icons.check_rounded),
        ],
      ),
      const SizedBox(height: 10),
      const _GhostButton(
        label: 'اقرأ الاتجاه',
        icon: Icons.auto_awesome_rounded,
      ),
      const SizedBox(height: 18),
      const _SectionTitle('آخر القياسات'),
      const SizedBox(height: 10),
      if (state != HealthLoadState.ready)
        HealthStateCard(state: state, onRetry: () {}, message: state == HealthLoadState.empty
            ? 'لا توجد قياسات مسجلة بعد.'
            : null)
      else
      _Sheet(
        children: <Widget>[
          _Row(
            icon: Icons.favorite_rounded,
            color: appPalette.waterBlue,
            title: 'ضغط الدم · 120/80',
            detail: 'اليوم · 8:00 ص',
            badge: 'طبيعي',
          ),
          _Row(
            icon: Icons.water_drop_rounded,
            color: appPalette.green,
            title: 'سكر صائم · 96',
            detail: 'اليوم · 7:30 ص',
            badge: 'طبيعي',
          ),
          _Row(
            icon: Icons.favorite_rounded,
            color: appPalette.waterBlue,
            title: 'ضغط الدم · 132/85',
            detail: 'أمس · 9:10 م',
            badge: 'مرحلة أولى',
            badgeColor: appPalette.warning,
          ),
          _Row(
            icon: Icons.monitor_weight_rounded,
            color: appPalette.purple,
            title: 'الوزن · 78.4 كجم',
            detail: '10 ديسمبر · 8:30 ص',
          ),
        ],
      ),
      const SizedBox(height: 14),
      const _Note(text: 'هذا ليس تشخيصًا، والطبيب هو من يقرر.'),
    ]);
  }
}

// ---------------------------------------------------------------------------
// 3. Medical history
// ---------------------------------------------------------------------------

class MedicalHistoryScreen extends StatelessWidget {
  const MedicalHistoryScreen({super.key, this.state = HealthLoadState.ready});

  final HealthLoadState state;

  @override
  Widget build(BuildContext context) {
    return _page(context, 'التاريخ المرضي', 'حساسية، أمراض مزمنة، عمليات، تاريخ عائلي', <Widget>[
      if (state != HealthLoadState.ready)
        HealthStateCard(state: state, onRetry: () {}, message: state == HealthLoadState.empty
            ? 'لم تُضف عناصر بعد.'
            : null)
      else
      _HistoryCard(
        icon: Icons.warning_amber_rounded,
        color: appPalette.red,
        title: 'الحساسية',
        hint: 'أضف حساسية',
        items: <String>['البنسلين', 'الفول السوداني'],
      ),
      const SizedBox(height: 10),
      _HistoryCard(
        icon: Icons.monitor_heart_rounded,
        color: appPalette.waterBlue,
        title: 'أمراض مزمنة',
        hint: 'أضف مرضًا مزمنًا',
        items: <String>['ارتفاع ضغط الدم'],
      ),
      const SizedBox(height: 10),
      _HistoryCard(
        icon: Icons.local_hospital_rounded,
        color: appPalette.purple,
        title: 'عمليات سابقة',
        hint: 'أضف عملية',
        items: <String>['استئصال الزائدة 2019'],
      ),
      const SizedBox(height: 10),
      _HistoryCard(
        icon: Icons.groups_rounded,
        color: appPalette.green,
        title: 'تاريخ عائلي',
        hint: 'أضف حالة عائلية',
        items: <String>['سكري من الدرجة الثانية'],
      ),
      const SizedBox(height: 14),
      const _Note(text: 'هذا ليس تشخيصًا، والطبيب هو من يقرر.'),
    ]);
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.hint,
    required this.items,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String hint;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return _Card(
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: appPalette.tint(color),
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 19, color: color),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: TextStyle(
                color: appPalette.text,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 11),
        Row(
          children: <Widget>[
            Expanded(child: _Input(value: hint, muted: true, height: 42)),
            const SizedBox(width: 8),
            SizedBox(
              height: 42,
              width: 78,
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: appPalette.primary,
                  foregroundColor: appPalette.onPrimary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: const Text(
                  'إضافة',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: <Widget>[
            for (final String item in items)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: appPalette.tint(color),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      item,
                      style: TextStyle(
                        color: color,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Icon(Icons.close_rounded, size: 13, color: color),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 4. Medication reminders
// ---------------------------------------------------------------------------

class MedicationRemindersScreen extends StatelessWidget {
  const MedicationRemindersScreen({
    super.key,
    this.state = HealthLoadState.ready,
  });

  final HealthLoadState state;

  @override
  Widget build(BuildContext context) {
    return _page(context, 'تذكير الأدوية', '3 أدوية · تذكير لكل جرعة', <Widget>[
      _Card(
        children: <Widget>[
          const _Label('الدواء'),
          const _Input(value: 'فيتامين د 1000'),
          const SizedBox(height: 11),
          const _Label('الجرعة'),
          const _Input(value: 'حبة واحدة'),
          const SizedBox(height: 11),
          const _Label('المواعيد'),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: const <Widget>[
              _Chip(label: '8:00 ص', selected: true, icon: Icons.close_rounded),
              _Chip(label: '8:00 م', selected: true, icon: Icons.close_rounded),
              _Chip(label: 'إضافة موعد', icon: Icons.add_rounded),
            ],
          ),
          const SizedBox(height: 11),
          const _Label('ملاحظة'),
          const _Input(value: 'بعد الأكل', muted: true),
          const SizedBox(height: 13),
          const _PrimaryButton(label: 'إضافة دواء', icon: Icons.add_rounded),
        ],
      ),
      const SizedBox(height: 18),
      const _SectionTitle('أدويتك'),
      const SizedBox(height: 10),
      if (state != HealthLoadState.ready)
        HealthStateCard(state: state, onRetry: () {}, message: state == HealthLoadState.empty
            ? 'لم تُضف أدوية بعد.'
            : null)
      else
      _Sheet(
        children: <Widget>[
          _Row(
            icon: Icons.medication_rounded,
            color: appPalette.green,
            title: 'فيتامين د 1000',
            detail: 'حبة واحدة · بعد الأكل · 8:00 م',
          ),
          _Row(
            icon: Icons.medication_rounded,
            color: appPalette.accent,
            title: 'ميتفورمين 500',
            detail: 'حبة · قبل الأكل · 8:00 ص و8:00 م',
          ),
          _Row(
            icon: Icons.medication_rounded,
            color: appPalette.orange,
            title: 'أوميغا 3',
            detail: 'كبسولة · بعد الغداء · 1:00 م',
          ),
        ],
      ),
      const SizedBox(height: 14),
      const _Note(text: 'هذا ليس تشخيصًا، والطبيب هو من يقرر.'),
    ]);
  }
}

// ---------------------------------------------------------------------------
// 5. Drug guide
// ---------------------------------------------------------------------------

class DrugGuideScreen extends StatelessWidget {
  const DrugGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _page(context, 'دليل الدواء', 'اكتب العرض الذي تشكو منه', <Widget>[
      _Card(
        children: <Widget>[
          const _Input(
            value: 'اكتب عرضك، مثال: صداع',
            muted: true,
            trailing: Icons.search_rounded,
            height: 50,
          ),
          const SizedBox(height: 11),
          const _PrimaryButton(
            label: 'اعرض الخيارات',
            icon: Icons.search_rounded,
          ),
        ],
      ),
      const SizedBox(height: 18),
      const _SectionTitle('مواضيع جاهزة'),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: const <Widget>[
          _Chip(label: 'زكام'),
          _Chip(label: 'صداع'),
          _Chip(label: 'مغص'),
          _Chip(label: 'حساسية'),
          _Chip(label: 'ألم ظهر'),
          _Chip(label: 'ألم أعصاب'),
          _Chip(label: 'فيتامين C'),
          _Chip(label: 'مزيد من المواضيع', icon: Icons.add_rounded),
        ],
      ),
      const SizedBox(height: 18),
      _Card(
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: appPalette.accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'خيارات بدون وصفة، مع التحذيرات ومتى تراجع الطبيب. الدليل يدلّك ولا يصف لك دواءً.',
                  style: TextStyle(
                    color: appPalette.text,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ]);
  }
}
