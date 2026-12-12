import 'package:flutter/material.dart';

import '../../app/app_palette.dart';
import '../../models/medical_history.dart';
import '../../models/medication.dart';
import '../../models/vitals.dart';
import '../../models/weight_entry.dart';
import '../../services/app_feedback.dart';
import '../../services/blood_pressure_repository.dart';
import '../../services/blood_sugar_repository.dart';
import '../../services/medical_history_repository.dart';
import '../../services/medication_repository.dart';
import '../../services/reminders/reminder_coordinator.dart';
import '../../services/repositories.dart';
import '../../services/weight_repository.dart';
import '../../widgets/app_page_header.dart';
import '../common/app_dialogs.dart';
import '../common/app_format.dart';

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
  const _PrimaryButton({
    required this.label,
    required this.icon,
    this.onPressed,
    this.busy = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: ElevatedButton.icon(
        onPressed: busy ? null : onPressed,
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
  const _GhostButton({
    required this.label,
    required this.icon,
    this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: OutlinedButton.icon(
        onPressed: onPressed,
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
    this.onTap,
  });

  final String value;
  final bool muted;
  final IconData? trailing;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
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
      ),
    );
  }
}

/// An editable field drawn exactly like [_Input], so a form and a read-only
/// value look the same on the health screens.
class _TextField extends StatelessWidget {
  const _TextField({
    required this.controller,
    this.hint,
    this.keyboardType,
    this.onSubmitted,
    this.height = 48,
  });

  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onSubmitted;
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
      alignment: AlignmentDirectional.centerStart,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.done,
        style: TextStyle(
          color: appPalette.text,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          hintText: hint,
          hintStyle: TextStyle(
            color: appPalette.muted,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    this.selected = false,
    this.icon,
    this.onTap,
  });

  final String label;
  final bool selected;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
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
      ),
    );
  }
}

class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.options,
    required this.selected,
    this.onSelected,
  });

  final List<String> options;
  final int selected;
  final ValueChanged<int>? onSelected;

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
              child: GestureDetector(
                onTap: onSelected == null ? null : () => onSelected!(i),
                behavior: HitTestBehavior.opaque,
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
    this.onDelete,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String detail;
  final String? badge;
  final Color? badgeColor;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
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
          if (onDelete != null)
            IconButton(
              onPressed: onDelete,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 19,
                color: appPalette.muted,
              ),
            ),
        ],
      ),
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

/// One row in "آخر القياسات", built from a pressure reading, a sugar reading
/// or a weigh-in.
class _MeasurementItem {
  const _MeasurementItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.detail,
    required this.at,
    this.badge,
    this.badgeColor,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String detail;
  final DateTime at;
  final String? badge;
  final Color? badgeColor;
}

class MeasurementsScreen extends StatefulWidget {
  const MeasurementsScreen({
    super.key,
    this.state = HealthLoadState.ready,
    this.pressureRepository,
    this.sugarRepository,
    this.weightRepository,
  });

  /// Forces a load state instead of reading the stores. The tests use it to
  /// draw the loading, empty and error cards; the app never passes it.
  final HealthLoadState state;
  final BloodPressureRepository? pressureRepository;
  final BloodSugarRepository? sugarRepository;
  final WeightRepository? weightRepository;

  @override
  State<MeasurementsScreen> createState() => _MeasurementsScreenState();
}

class _MeasurementsScreenState extends State<MeasurementsScreen> {
  late final BloodPressureRepository _pressure =
      widget.pressureRepository ?? createBloodPressureRepository();
  late final BloodSugarRepository _sugar =
      widget.sugarRepository ?? createBloodSugarRepository();
  late final WeightRepository _weight =
      widget.weightRepository ?? createWeightRepository();

  late HealthLoadState _listState = widget.state;
  List<BloodPressureReading> _pressures = <BloodPressureReading>[];
  List<BloodSugarReading> _sugars = <BloodSugarReading>[];
  List<WeightEntry> _weights = <WeightEntry>[];

  int _type = 0;
  DateTime _measuredAt = DateTime.now();
  BloodSugarContext _context = BloodSugarContext.fasting;
  final TextEditingController _systolic = TextEditingController();
  final TextEditingController _diastolic = TextEditingController();
  final TextEditingController _pulse = TextEditingController();
  final TextEditingController _sugarValue = TextEditingController();
  final TextEditingController _weightValue = TextEditingController();
  bool _saving = false;
  String? _formError;

  @override
  void initState() {
    super.initState();
    if (widget.state == HealthLoadState.ready) _load();
  }

  @override
  void didUpdateWidget(covariant MeasurementsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state == oldWidget.state) return;
    if (widget.state == HealthLoadState.ready) {
      _load();
    } else {
      setState(() => _listState = widget.state);
    }
  }

  @override
  void dispose() {
    _systolic.dispose();
    _diastolic.dispose();
    _pulse.dispose();
    _sugarValue.dispose();
    _weightValue.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _listState = HealthLoadState.loading);
    try {
      final List<BloodPressureReading> pressures = await _pressure
          .getReadings();
      final List<BloodSugarReading> sugars = await _sugar.getReadings();
      final List<WeightEntry> weights = await _weight.getEntries();
      if (!mounted) return;
      setState(() {
        _pressures = pressures;
        _sugars = sugars;
        _weights = weights;
        _listState = pressures.isEmpty && sugars.isEmpty && weights.isEmpty
            ? HealthLoadState.empty
            : HealthLoadState.ready;
      });
    } catch (error) {
      AppLog.warn('lib/screens/health/health_screens.dart', error);
      if (!mounted) return;
      setState(() => _listState = HealthLoadState.error);
    }
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _measuredAt,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      _measuredAt = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _measuredAt.hour,
        _measuredAt.minute,
      );
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _formError = null;
    });
    try {
      if (_type == 0) {
        final int? systolic = int.tryParse(
          appLatinDigits(_systolic.text).trim(),
        );
        final int? diastolic = int.tryParse(
          appLatinDigits(_diastolic.text).trim(),
        );
        if (systolic == null || diastolic == null) {
          setState(() => _formError = 'اكتب الانقباضي والانبساطي بالأرقام.');
          return;
        }
        final int? pulse = int.tryParse(appLatinDigits(_pulse.text).trim());
        await _pressure.addReading(
          systolic: systolic,
          diastolic: diastolic,
          measuredAt: _measuredAt,
          pulse: pulse,
          note: null,
        );
        _systolic.clear();
        _diastolic.clear();
        _pulse.clear();
      } else if (_type == 1) {
        final double? value = double.tryParse(
          appLatinDigits(_sugarValue.text).trim(),
        );
        if (value == null) {
          setState(() => _formError = 'اكتب قيمة السكر بالأرقام.');
          return;
        }
        await _sugar.addReading(
          value: value,
          context: _context,
          measuredAt: _measuredAt,
        );
        _sugarValue.clear();
      } else {
        final double? value = double.tryParse(
          appLatinDigits(_weightValue.text).trim(),
        );
        if (value == null) {
          setState(() => _formError = 'اكتب الوزن بالكيلوجرام.');
          return;
        }
        await _weight.addEntry(weightKg: value, recordedAt: _measuredAt);
        _weightValue.clear();
      }
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('تم حفظ القياس.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (error) {
      AppLog.warn('lib/screens/health/health_screens.dart', error);
      if (!mounted) return;
      setState(() => _formError = 'تعذّر حفظ القياس. تحقّق من القيم.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// "اليوم · 8:00 ص" / "أمس · 9:10 م" / "10 ديسمبر · 8:30 ص".
  String _when(DateTime at) {
    final DateTime now = DateTime.now();
    final DateTime day = DateTime(at.year, at.month, at.day);
    final DateTime today = DateTime(now.year, now.month, now.day);
    final String clock = appTimeText(context, at);
    if (day == today) return 'اليوم · $clock';
    if (day == today.subtract(const Duration(days: 1))) return 'أمس · $clock';
    return '${appFormatDate(context, at)} · $clock';
  }

  /// A plain label, not a diagnosis: 120/80 reads as normal, and only a
  /// reading that is clearly above the usual range is called high.
  static (String, Color) _pressureBadge(BloodPressureReading reading) {
    if (reading.systolic >= 140 || reading.diastolic >= 90) {
      return ('مرتفع', appPalette.red);
    }
    if (reading.systolic >= 130 || reading.diastolic >= 85) {
      return ('مرتفع قليلاً', appPalette.warning);
    }
    if (reading.systolic < 90 || reading.diastolic < 60) {
      return ('منخفض', appPalette.warning);
    }
    return ('طبيعي', appPalette.green);
  }

  static (String, Color) _sugarBadge(BloodSugarReading reading) {
    final bool fasting = reading.context == BloodSugarContext.fasting;
    final double high = fasting ? 126 : 200;
    final double watch = fasting ? 100 : 140;
    if (reading.value >= high) return ('مرتفع', appPalette.red);
    if (reading.value >= watch) return ('يحتاج متابعة', appPalette.warning);
    if (reading.value < 70) return ('منخفض', appPalette.warning);
    return ('طبيعي', appPalette.green);
  }

  List<_MeasurementItem> _items() {
    final List<_MeasurementItem> items = <_MeasurementItem>[];
    for (final BloodPressureReading reading in _pressures) {
      final (String, Color) badge = _pressureBadge(reading);
      items.add(
        _MeasurementItem(
          icon: Icons.favorite_rounded,
          color: appPalette.waterBlue,
          title: 'ضغط الدم · ${reading.valueText}',
          detail: _when(reading.measuredAt),
          at: reading.measuredAt,
          badge: badge.$1,
          badgeColor: badge.$2,
        ),
      );
    }
    for (final BloodSugarReading reading in _sugars) {
      final (String, Color) badge = _sugarBadge(reading);
      items.add(
        _MeasurementItem(
          icon: Icons.water_drop_rounded,
          color: appPalette.green,
          title: 'سكر ${reading.context.arabic} · ${reading.valueText}',
          detail: _when(reading.measuredAt),
          at: reading.measuredAt,
          badge: badge.$1,
          badgeColor: badge.$2,
        ),
      );
    }
    for (final WeightEntry entry in _weights) {
      items.add(
        _MeasurementItem(
          icon: Icons.monitor_weight_rounded,
          color: appPalette.purple,
          title: 'الوزن · ${appNumber(entry.weightKg, decimals: 1)} كجم',
          detail: _when(entry.recordedAt),
          at: entry.recordedAt,
        ),
      );
    }
    items.sort((_MeasurementItem a, _MeasurementItem b) => b.at.compareTo(a.at));
    return items.take(8).toList(growable: false);
  }

  bool _hasPressureToday() {
    final DateTime now = DateTime.now();
    return _pressures.any(
      (BloodPressureReading reading) =>
          reading.measuredAt.year == now.year &&
          reading.measuredAt.month == now.month &&
          reading.measuredAt.day == now.day,
    );
  }

  bool _hasSugarToday() {
    final DateTime now = DateTime.now();
    return _sugars.any(
      (BloodSugarReading reading) =>
          reading.measuredAt.year == now.year &&
          reading.measuredAt.month == now.month &&
          reading.measuredAt.day == now.day,
    );
  }

  void _showTrend() {
    final List<BloodPressureReading> pressures = _pressures
        .take(7)
        .toList(growable: false);
    final List<BloodSugarReading> sugars = _sugars
        .take(7)
        .toList(growable: false);
    final String pressureLine = pressures.isEmpty
        ? 'لا توجد قراءات ضغط بعد.'
        : 'متوسط الضغط آخر ${pressures.length} قراءة: '
              '${(pressures.map((BloodPressureReading r) => r.systolic).reduce((int a, int b) => a + b) / pressures.length).round()}'
              '/'
              '${(pressures.map((BloodPressureReading r) => r.diastolic).reduce((int a, int b) => a + b) / pressures.length).round()}';
    final String sugarLine = sugars.isEmpty
        ? 'لا توجد قراءات سكر بعد.'
        : 'متوسط السكر آخر ${sugars.length} قراءة: '
              '${(sugars.map((BloodSugarReading r) => r.value).reduce((double a, double b) => a + b) / sugars.length).toStringAsFixed(0)} '
              'ملغ/دسل';
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: appPalette.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (BuildContext sheetContext) => Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(18, 18, 18, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'اتجاه القياسات',
              style: TextStyle(
                color: appPalette.text,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              pressureLine,
              style: TextStyle(
                color: appPalette.text,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              sugarLine,
              style: TextStyle(
                color: appPalette.text,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'هذا ليس تشخيصًا، والطبيب هو من يقرر.',
              style: TextStyle(color: appPalette.muted, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool missingPressure = !_hasPressureToday();
    final bool missingSugar = !_hasSugarToday();
    return _page(context, 'متابعة القياسات', 'ضغط، سكر، وزن', <Widget>[
      if (missingPressure || missingSugar) ...<Widget>[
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
                      missingSugar
                          ? 'لم تسجّل قياس السكر اليوم'
                          : 'لم تسجّل قياس الضغط اليوم',
                      style: TextStyle(
                        color: appPalette.accent,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
      _Card(
        children: <Widget>[
          const _Label('النوع'),
          _Segmented(
            options: const <String>['ضغط', 'سكر', 'وزن'],
            selected: _type,
            onSelected: (int index) => setState(() {
              _type = index;
              _formError = null;
            }),
          ),
          const SizedBox(height: 12),
          const _Label('التاريخ'),
          _Input(
            value: appFormatDate(context, _measuredAt),
            trailing: Icons.calendar_month_rounded,
            onTap: _pickDate,
          ),
          const SizedBox(height: 12),
          if (_type == 0) ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const _Label('الانقباضي'),
                      _TextField(
                        controller: _systolic,
                        hint: '120',
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const _Label('الانبساطي'),
                      _TextField(
                        controller: _diastolic,
                        hint: '80',
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const _Label('النبض (اختياري)'),
            _TextField(
              controller: _pulse,
              hint: '72',
              keyboardType: TextInputType.number,
            ),
          ] else if (_type == 1) ...<Widget>[
            _Label('القيمة (ملغ/دسل)'),
            _TextField(
              controller: _sugarValue,
              hint: '96',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: 12),
            const _Label('الوقت'),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: <Widget>[
                for (final BloodSugarContext option in BloodSugarContext.values)
                  _Chip(
                    label: option.arabic,
                    selected: _context == option,
                    onTap: () => setState(() => _context = option),
                  ),
              ],
            ),
          ] else ...<Widget>[
            const _Label('الوزن (كجم)'),
            _TextField(
              controller: _weightValue,
              hint: '78.4',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
          ],
          if (_formError != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              _formError!,
              style: TextStyle(color: appPalette.red, fontSize: 11.5),
            ),
          ],
          const SizedBox(height: 13),
          _PrimaryButton(
            label: 'حفظ القياس',
            icon: Icons.check_rounded,
            busy: _saving,
            onPressed: _save,
          ),
        ],
      ),
      const SizedBox(height: 10),
      _GhostButton(
        label: 'اقرأ الاتجاه',
        icon: Icons.auto_awesome_rounded,
        onPressed: _showTrend,
      ),
      const SizedBox(height: 18),
      const _SectionTitle('آخر القياسات'),
      const SizedBox(height: 10),
      if (_listState != HealthLoadState.ready)
        HealthStateCard(
          state: _listState,
          onRetry: _load,
          message: _listState == HealthLoadState.empty
              ? 'لا توجد قياسات مسجلة بعد.'
              : null,
        )
      else
        _Sheet(
          children: <Widget>[
            for (final _MeasurementItem item in _items())
              _Row(
                icon: item.icon,
                color: item.color,
                title: item.title,
                detail: item.detail,
                badge: item.badge,
                badgeColor: item.badgeColor,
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

class MedicalHistoryScreen extends StatefulWidget {
  const MedicalHistoryScreen({
    super.key,
    this.state = HealthLoadState.ready,
    this.repository,
  });

  /// Forces a load state instead of reading the store; used by the tests.
  final HealthLoadState state;
  final MedicalHistoryRepository? repository;

  @override
  State<MedicalHistoryScreen> createState() => _MedicalHistoryScreenState();
}

class _MedicalHistoryScreenState extends State<MedicalHistoryScreen> {
  late final MedicalHistoryRepository _repository =
      widget.repository ?? createMedicalHistoryRepository();

  late HealthLoadState _listState = widget.state;
  MedicalHistory _history = MedicalHistory.empty;
  bool _saving = false;

  /// The suggestions each group offers above its free field.
  static const Map<MedicalHistoryGroup, List<String>> _suggestions =
      <MedicalHistoryGroup, List<String>>{
        MedicalHistoryGroup.allergies: <String>[
          'البنسلين',
          'الفول السوداني',
          'الأسبرين',
          'حبوب اللقاح',
          'المكسرات',
        ],
        MedicalHistoryGroup.conditions: <String>[
          'ارتفاع ضغط الدم',
          'السكري',
          'الربو',
          'الأنيميا',
          'الغدة الدرقية',
        ],
        MedicalHistoryGroup.surgeries: <String>[
          'استئصال الزائدة',
          'عملية الغضروف',
          'عملية العيون',
          'عملية الفتق',
        ],
        MedicalHistoryGroup.family: <String>[
          'السكري',
          'ضغط الدم',
          'أمراض القلب',
          'السرطان',
          'الفشل الكلوي',
        ],
      };

  @override
  void initState() {
    super.initState();
    if (widget.state == HealthLoadState.ready) _load();
  }

  @override
  void didUpdateWidget(covariant MedicalHistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state == oldWidget.state) return;
    if (widget.state == HealthLoadState.ready) {
      _load();
    } else {
      setState(() => _listState = widget.state);
    }
  }

  Future<void> _load() async {
    setState(() => _listState = HealthLoadState.loading);
    try {
      final MedicalHistory history = await _repository.getHistory();
      if (!mounted) return;
      setState(() {
        _history = history;
        _listState = history.isEmpty
            ? HealthLoadState.empty
            : HealthLoadState.ready;
      });
    } catch (error) {
      AppLog.warn('lib/screens/health/health_screens.dart', error);
      if (!mounted) return;
      setState(() => _listState = HealthLoadState.error);
    }
  }

  Future<void> _change(MedicalHistory next) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _history = next;
    });
    try {
      await _repository.save(next);
      if (!mounted) return;
      setState(() {
        _listState = next.isEmpty
            ? HealthLoadState.empty
            : HealthLoadState.ready;
      });
    } catch (error) {
      AppLog.warn('lib/screens/health/health_screens.dart', error);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('تعذّر حفظ التغيير.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      await _load();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _page(
      context,
      'التاريخ المرضي',
      'حساسية، أمراض مزمنة، عمليات، تاريخ عائلي',
      <Widget>[
        if (_listState == HealthLoadState.loading ||
            _listState == HealthLoadState.error)
          HealthStateCard(state: _listState, onRetry: _load)
        else ...<Widget>[
          if (_listState == HealthLoadState.empty) ...<Widget>[
            HealthStateCard(
              state: HealthLoadState.empty,
              message: 'لم تُضف عناصر بعد.',
            ),
            const SizedBox(height: 10),
          ],
          for (final MedicalHistoryGroup group in MedicalHistoryGroup.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _HistoryCard(
                group: group,
                items: _history.of(group),
                suggestions: _suggestions[group] ?? const <String>[],
                onAdd: (String text) =>
                    _change(_history.withAdded(group, text)),
                onRemove: (String text) =>
                    _change(_history.withRemoved(group, text)),
              ),
            ),
        ],
        const SizedBox(height: 4),
        const _Note(text: 'هذا ليس تشخيصًا، والطبيب هو من يقرر.'),
      ],
    );
  }
}

class _HistoryCard extends StatefulWidget {
  const _HistoryCard({
    required this.group,
    required this.items,
    required this.suggestions,
    required this.onAdd,
    required this.onRemove,
  });

  final MedicalHistoryGroup group;
  final List<String> items;
  final List<String> suggestions;
  final ValueChanged<String> onAdd;
  final ValueChanged<String> onRemove;

  @override
  State<_HistoryCard> createState() => _HistoryCardState();
}

class _HistoryCardState extends State<_HistoryCard> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static const Map<MedicalHistoryGroup, (IconData, String, String)> _look =
      <MedicalHistoryGroup, (IconData, String, String)>{
        MedicalHistoryGroup.allergies: (
          Icons.warning_amber_rounded,
          'الحساسية',
          'أضف حساسية',
        ),
        MedicalHistoryGroup.conditions: (
          Icons.monitor_heart_rounded,
          'أمراض مزمنة',
          'أضف مرضًا مزمنًا',
        ),
        MedicalHistoryGroup.surgeries: (
          Icons.local_hospital_rounded,
          'عمليات سابقة',
          'أضف عملية',
        ),
        MedicalHistoryGroup.family: (
          Icons.groups_rounded,
          'تاريخ عائلي',
          'أضف حالة عائلية',
        ),
      };

  void _add(String text) {
    if (text.trim().isEmpty) return;
    widget.onAdd(text);
    _controller.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final (IconData icon, String title, String hint) = _look[widget.group]!;
    final Color color = switch (widget.group) {
      MedicalHistoryGroup.allergies => appPalette.red,
      MedicalHistoryGroup.conditions => appPalette.waterBlue,
      MedicalHistoryGroup.surgeries => appPalette.purple,
      MedicalHistoryGroup.family => appPalette.green,
    };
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
            Expanded(
              child: _TextField(
                controller: _controller,
                hint: hint,
                height: 42,
                onSubmitted: _add,
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 42,
              width: 78,
              child: ElevatedButton(
                onPressed: () => _add(_controller.text),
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
        if (widget.suggestions.isNotEmpty) ...<Widget>[
          const SizedBox(height: 9),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: <Widget>[
              for (final String suggestion in widget.suggestions)
                if (!widget.items.contains(suggestion))
                  _Chip(
                    label: suggestion,
                    onTap: () => _add(suggestion),
                  ),
            ],
          ),
        ],
        if (widget.items.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: <Widget>[
              for (final String item in widget.items)
                GestureDetector(
                  onTap: () => widget.onRemove(item),
                  child: Container(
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
                ),
            ],
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 4. Medication reminders
// ---------------------------------------------------------------------------

class MedicationRemindersScreen extends StatefulWidget {
  const MedicationRemindersScreen({
    super.key,
    this.state = HealthLoadState.ready,
    this.repository,
  });

  /// Forces a load state instead of reading the store; used by the tests.
  final HealthLoadState state;
  final MedicationRepository? repository;

  @override
  State<MedicationRemindersScreen> createState() =>
      _MedicationRemindersScreenState();
}

class _MedicationRemindersScreenState
    extends State<MedicationRemindersScreen> {
  late final MedicationRepository _repository =
      widget.repository ?? createMedicationRepository();

  late HealthLoadState _listState = widget.state;
  List<Medication> _medications = <Medication>[];
  final List<String> _times = <String>[];

  final TextEditingController _name = TextEditingController();
  final TextEditingController _dose = TextEditingController();
  final TextEditingController _note = TextEditingController();
  bool _saving = false;
  String? _formError;

  @override
  void initState() {
    super.initState();
    if (widget.state == HealthLoadState.ready) _load();
  }

  @override
  void didUpdateWidget(covariant MedicationRemindersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state == oldWidget.state) return;
    if (widget.state == HealthLoadState.ready) {
      _load();
    } else {
      setState(() => _listState = widget.state);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _dose.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _listState = HealthLoadState.loading);
    try {
      final List<Medication> medications = await _repository.getMedications();
      if (!mounted) return;
      setState(() {
        _medications = medications;
        _listState = medications.isEmpty
            ? HealthLoadState.empty
            : HealthLoadState.ready;
      });
    } catch (error) {
      AppLog.warn('lib/screens/health/health_screens.dart', error);
      if (!mounted) return;
      setState(() => _listState = HealthLoadState.error);
    }
  }

  String _clock(String time) {
    final List<String> parts = time.split(':');
    if (parts.length != 2) return time;
    final int hour = int.tryParse(parts[0]) ?? 0;
    final int minute = int.tryParse(parts[1]) ?? 0;
    return appClockText(context, TimeOfDay(hour: hour, minute: minute));
  }

  static String _two(int value) => value.toString().padLeft(2, '0');

  Future<void> _addTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked == null) return;
    final String time = '${_two(picked.hour)}:${_two(picked.minute)}';
    if (_times.contains(time)) return;
    setState(() {
      _times.add(time);
      _times.sort();
    });
  }

  Future<void> _add() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final String name = _name.text.trim();
    final String dose = _dose.text.trim();
    if (name.isEmpty || dose.isEmpty || _times.isEmpty) {
      setState(
        () => _formError = 'اكتب اسم الدواء وجرعته وموعدًا واحدًا على الأقل.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _formError = null;
    });
    try {
      await _repository.addMedication(
        name: name,
        dose: dose,
        times: List<String>.of(_times),
        note: _note.text,
      );
      _name.clear();
      _dose.clear();
      _note.clear();
      if (mounted) setState(() => _times.clear());
      await _load();
      await _syncReminders();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('تمت إضافة الدواء.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (error) {
      AppLog.warn('lib/screens/health/health_screens.dart', error);
      if (!mounted) return;
      setState(() => _formError = 'تعذّر حفظ الدواء. تحقّق من البيانات.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Keeps the phone's reminders in step with the medications on the device.
  Future<void> _syncReminders() async {
    try {
      await ReminderCoordinator.sync(medicationRepository: _repository);
    } catch (error) {
      // A device that cannot schedule notifications is not a failed save.
      AppLog.warn('lib/screens/health/health_screens.dart', error);
    }
  }

  Future<void> _logDose(Medication medication) async {
    final DateTime now = DateTime.now();
    final int taken = medication.takenToday(now);
    final String time = taken < medication.times.length
        ? medication.times[taken]
        : '${_two(now.hour)}:${_two(now.minute)}';
    try {
      await _repository.logDose(
        medicationId: medication.id,
        date: now,
        time: time,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('تم تسجيل جرعة ${_clock(time)}.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (error) {
      AppLog.warn('lib/screens/health/health_screens.dart', error);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('تعذّر تسجيل الجرعة.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  Future<void> _delete(Medication medication) async {
    final bool confirmed = await appConfirmDestructive(
      context,
      title: 'حذف الدواء',
      message: 'سيُحذف ${medication.name} ومواعيده من التذكير.',
      confirmLabel: 'حذف',
    );
    if (!confirmed) return;
    try {
      await _repository.deleteMedication(medication.id);
      await _load();
      await _syncReminders();
    } catch (error) {
      AppLog.warn('lib/screens/health/health_screens.dart', error);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('تعذّر حذف الدواء.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  /// "دواء واحد" / "دواءان" / "3 أدوية" / "11 دواءً".
  static String _countLabel(int count) {
    if (count == 1) return 'دواء واحد';
    if (count == 2) return 'دواءان';
    if (count <= 10) return '$count أدوية';
    return '$count دواءً';
  }

  String _detail(Medication medication) {
    final String base = medication.detailText(_clock);
    final int taken = medication.takenToday(DateTime.now());
    if (taken == 0) return base;
    return '$base · تم اليوم $taken من ${medication.times.length}';
  }

  @override
  Widget build(BuildContext context) {
    return _page(
      context,
      'تذكير الأدوية',
      '${_countLabel(_medications.length)} · تذكير لكل جرعة',
      <Widget>[
        _Card(
          children: <Widget>[
            const _Label('الدواء'),
            _TextField(controller: _name, hint: 'مثال: فيتامين د 1000'),
            const SizedBox(height: 11),
            const _Label('الجرعة'),
            _TextField(controller: _dose, hint: 'حبة واحدة'),
            const SizedBox(height: 11),
            const _Label('المواعيد'),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: <Widget>[
                for (final String time in _times)
                  _Chip(
                    label: _clock(time),
                    selected: true,
                    icon: Icons.close_rounded,
                    onTap: () => setState(() => _times.remove(time)),
                  ),
                _Chip(
                  label: 'إضافة موعد',
                  icon: Icons.add_rounded,
                  onTap: _addTime,
                ),
              ],
            ),
            const SizedBox(height: 11),
            const _Label('ملاحظة'),
            _TextField(controller: _note, hint: 'بعد الأكل'),
            if (_formError != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                _formError!,
                style: TextStyle(color: appPalette.red, fontSize: 11.5),
              ),
            ],
            const SizedBox(height: 13),
            _PrimaryButton(
              label: 'إضافة دواء',
              icon: Icons.add_rounded,
              busy: _saving,
              onPressed: _add,
            ),
          ],
        ),
        const SizedBox(height: 18),
        const _SectionTitle('أدويتك'),
        const SizedBox(height: 10),
        if (_listState != HealthLoadState.ready)
          HealthStateCard(
            state: _listState,
            onRetry: _load,
            message: _listState == HealthLoadState.empty
                ? 'لم تُضف أدوية بعد.'
                : null,
          )
        else
          _Sheet(
            children: <Widget>[
              for (final Medication medication in _medications)
                _Row(
                  icon: Icons.medication_rounded,
                  color: medication.hasDoseToday
                      ? appPalette.green
                      : appPalette.accent,
                  title: medication.name,
                  detail: _detail(medication),
                  onTap: () => _logDose(medication),
                  onDelete: () => _delete(medication),
                ),
            ],
          ),
        const SizedBox(height: 14),
        const _Note(text: 'هذا ليس تشخيصًا، والطبيب هو من يقرر.'),
      ],
    );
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
