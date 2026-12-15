import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../models/medical_history.dart';
import '../../models/lab_report.dart';
import '../../models/medication.dart';
import '../../models/medicine_guide.dart';
import '../../models/vitals.dart';
import '../../models/vitals_assessment.dart';
import '../../models/weight_entry.dart';
import '../../services/app_feedback.dart';
import '../../services/blood_pressure_repository.dart';
import '../../services/vitals_delete_outcome.dart';
import '../../services/blood_sugar_repository.dart';
import '../../services/medical_history_repository.dart';
import '../../services/api/api_exception.dart';
import '../../services/lab_reading_repository.dart';
import '../../services/medication_repository.dart';
import '../../services/medicine_guide_repository.dart';
import '../../services/profile_data_store.dart';
import '../../services/reminders/reminder_coordinator.dart';
import '../../services/repositories.dart';
import '../../services/vitals_analyzer.dart';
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
    watchAppPalette(context);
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
    watchAppPalette(context);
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
    watchAppPalette(context);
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
    watchAppPalette(context);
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
    watchAppPalette(context);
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
    watchAppPalette(context);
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
    this.trailing,
    this.onTap,
  });

  final String value;
  final IconData? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
      height: 48,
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
                color: appPalette.text,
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
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onSubmitted;
  final double height;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    return Container(
      height: height,
      padding: EdgeInsets.symmetric(
        horizontal: 13,
        vertical: maxLines == 1 ? 0 : 10,
      ),
      decoration: BoxDecoration(
        color: appPalette.fieldFill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: appPalette.border),
      ),
      alignment: maxLines == 1
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.topStart,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        onSubmitted: onSubmitted,
        maxLines: maxLines,
        textInputAction: maxLines == 1
            ? TextInputAction.done
            : TextInputAction.newline,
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
    watchAppPalette(context);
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
    watchAppPalette(context);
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
    watchAppPalette(context);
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
    watchAppPalette(context);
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
    watchAppPalette(context);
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
    watchAppPalette(context);
    if (state == HealthLoadState.ready) return const SizedBox.shrink();

    final bool loading = state == HealthLoadState.loading;
    final bool error = state == HealthLoadState.error;
    final Color color = error ? appPalette.red : appPalette.muted;
    final String text = message ??
        (loading
            ? tr(context, 'healthLoading')
            : error
            ? tr(context, 'healthLoadFailed')
            : tr(context, 'healthNoData'));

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
            SizedBox(height: 10),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: appPalette.accent,
              ),
              child: Text(tr(context, 'healthRetry')),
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

class LabReadingScreen extends StatefulWidget {
  const LabReadingScreen({
    super.key,
    this.state = HealthLoadState.ready,
    this.repository,
  });

  /// Forces a load state instead of reading a report; used by the tests.
  final HealthLoadState state;
  final LabReadingRepository? repository;

  @override
  State<LabReadingScreen> createState() => _LabReadingScreenState();
}

class _LabReadingScreenState extends State<LabReadingScreen> {
  /// The API's own upload limit.
  static const int maxFileBytes = 12 * 1024 * 1024;

  late final LabReadingRepository _repository =
      widget.repository ?? createLabReadingRepository();

  late HealthLoadState _listState = widget.state;
  int _mode = 0;
  LabReport? _report;
  String? _pickedName;
  List<int>? _pickedBytes;
  bool _busy = false;
  String? _error;
  final TextEditingController _values = TextEditingController();

  @override
  void initState() {
    super.initState();
    _values.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _values.dispose();
    super.dispose();
  }

  bool get _hasInput => _mode == 0 ? _pickedBytes != null : _values.text.trim().isNotEmpty;

  String _lang(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'en';

  /// The API picks its reference range by sex. The profile keeps the gender,
  /// and a report with no profile falls back to the male range.
  Future<String> _sex() async {
    try {
      final ProfileData data = await ProfileDataStore.load();
      final String gender = '${data.gender ?? ''}'.toLowerCase();
      if (gender.startsWith('f') || gender.contains('female') || gender.contains('أنث')) {
        return 'female';
      }
    } catch (error) {
      AppLog.warn('lib/screens/health/health_screens.dart', error);
    }
    return 'male';
  }

  Future<void> _pickFile() async {
    try {
      final List<PlatformFile> files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: <String>['pdf', 'jpg', 'jpeg', 'png', 'webp'],
      );
      if (files.isEmpty) return;
      final PlatformFile file = files.first;
      final int size = file.lengthSync() ?? 0;
      if (size > maxFileBytes) {
        if (!mounted) return;
        setState(() => _error = tr(context, 'healthLabsFileTooBig'));
        return;
      }
      final Uint8List bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pickedName = file.name;
        _pickedBytes = bytes;
        _error = null;
      });
    } catch (error) {
      AppLog.warn('lib/screens/health/health_screens.dart', error);
      if (!mounted) return;
      setState(() => _error = tr(context, 'healthLabsFailed'));
    }
  }

  /// The service takes up to 20000 characters of typed report text.
  static const int _labTextLimit = 20000;

  Future<void> _read() async {
    if (_busy || !_hasInput) return;
    if (_mode == 1 && _values.text.trim().length > _labTextLimit) {
      setState(() => _error = tr(context, 'healthLabsTextTooLong'));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _listState = HealthLoadState.loading;
    });
    try {
      final String lang = _lang(context);
      final String sex = await _sex();
      final LabReport report = _mode == 0
          ? await _repository.readFile(
              bytes: _pickedBytes ?? const <int>[],
              fileName: _pickedName ?? 'report',
              lang: lang,
              sex: sex,
            )
          : await _repository.readText(
              text: _values.text.trim(),
              lang: lang,
              sex: sex,
            );
      if (!mounted) return;
      setState(() {
        _report = report;
        _busy = false;
        if (report.needsText) {
          // The upload had no readable text: offer the numbers box instead.
          _mode = 1;
          _listState = HealthLoadState.empty;
          _error = tr(context, 'healthLabsNeedsText');
        } else if (report.isEmpty) {
          _listState = HealthLoadState.empty;
        } else {
          _listState = HealthLoadState.ready;
        }
      });
    } catch (error) {
      AppLog.warn('lib/screens/health/health_screens.dart', error);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _listState = HealthLoadState.error;
        _error = error is ApiException ? error.message : null;
      });
    }
  }

  String _summaryLine(BuildContext context) {
    final LabReport? report = _report;
    if (report == null) return '';
    final bool arabic = Localizations.localeOf(context).languageCode == 'ar';
    final String server = arabic ? report.summaryAr : report.summaryEn;
    if (server.isNotEmpty) return server;
    final List<String> parts = <String>[
      trArgs(context, 'healthSummaryNormal', <String>['${report.countWithStatus('normal')}']),
    ];
    final int low = report.countWithStatus('low');
    final int high = report.countWithStatus('high');
    if (low > 0) {
      parts.add(trArgs(context, 'healthSummaryLow', <String>['$low']));
    }
    if (high > 0) {
      parts.add(trArgs(context, 'healthSummaryFollow', <String>['$high']));
    }
    return trArgs(context, 'healthSummaryLine', <String>[
      '${report.readCount}',
      parts.join(' · '),
    ]);
  }

  Color _statusColor(String status) => switch (status) {
    'low' => appPalette.warning,
    'high' => appPalette.red,
    _ => appPalette.green,
  };

  String _statusLabel(BuildContext context, LabValue value) {
    final bool arabic = Localizations.localeOf(context).languageCode == 'ar';
    final String? server = arabic ? value.labelAr : value.labelEn;
    if (server != null && server.isNotEmpty) return server;
    return switch (value.status) {
      'low' => tr(context, 'healthStatusLow'),
      'high' => tr(context, 'healthStatusHigh'),
      _ => tr(context, 'healthStatusNormal'),
    };
  }

  List<String> _nextSteps(BuildContext context) {
    final LabReport? report = _report;
    if (report == null) return const <String>[];
    final bool arabic = Localizations.localeOf(context).languageCode == 'ar';
    final String text = arabic ? report.nextStepsAr : report.nextStepsEn;
    if (text.isEmpty) return const <String>[];
    return text
        .split(RegExp(r'\r?\n|•'))
        .map((String line) => line.replaceFirst(RegExp(r'^[-*\d.\s]+'), '').trim())
        .where((String line) => line.isNotEmpty)
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    final LabReport? report = _report;
    return _page(
      context,
      tr(context, 'healthLabsTitle'),
      tr(context, 'healthLabsSubtitle'),
      <Widget>[
        _Segmented(
          options: <String>[
            tr(context, 'healthLabsUploadMode'),
            tr(context, 'healthLabsNumbersMode'),
          ],
          selected: _mode,
          onSelected: (int index) => setState(() => _mode = index),
        ),
        const SizedBox(height: 12),
        if (_mode == 0)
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
                          _pickedName ?? tr(context, 'healthLabsNoFile'),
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
                          tr(context, 'healthLabsPrivacyNote'),
                          style: TextStyle(
                            color: appPalette.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _busy ? null : _pickFile,
                    style: TextButton.styleFrom(
                      foregroundColor: appPalette.accent,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 32),
                    ),
                    child: Text(
                      _pickedName == null
                          ? tr(context, 'healthLabsPickFile')
                          : tr(context, 'healthReplace'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (_pickedName != null)
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                              _pickedName = null;
                              _pickedBytes = null;
                            }),
                      style: TextButton.styleFrom(
                        foregroundColor: appPalette.red,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 32),
                      ),
                      child: Text(
                        tr(context, 'healthRemove'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          )
        else
          _Card(
            padding: 12,
            children: <Widget>[
              _TextField(
                controller: _values,
                hint: tr(context, 'healthLabsNumbersHint'),
                height: 116,
                maxLines: 5,
              ),
            ],
          ),
        const SizedBox(height: 12),
        _PrimaryButton(
          label: tr(context, 'healthReadResult'),
          icon: Icons.auto_awesome_rounded,
          busy: _busy,
          onPressed: _hasInput ? _read : null,
        ),
        const SizedBox(height: 10),
        _Note(
          text: tr(context, 'healthLabsPrivacyNote'),
          icon: Icons.lock_outline_rounded,
        ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: 10),
          Text(
            _error!,
            style: TextStyle(color: appPalette.red, fontSize: 11.5, height: 1.4),
          ),
        ],
        const SizedBox(height: 18),
        _SectionTitle(tr(context, 'healthSummary')),
        const SizedBox(height: 10),
        if (_listState == HealthLoadState.loading)
          HealthStateCard(state: HealthLoadState.loading)
        else if (report == null)
          HealthStateCard(
            state: HealthLoadState.empty,
            message: tr(context, 'healthNoResults'),
          )
        else
          _Card(
            children: <Widget>[
              Text(
                _summaryLine(context),
                style: TextStyle(
                  color: appPalette.text,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        const SizedBox(height: 18),
        _SectionTitle(tr(context, 'healthResults')),
        const SizedBox(height: 10),
        if (_listState == HealthLoadState.error)
          HealthStateCard(state: HealthLoadState.error, onRetry: _read)
        else if (report == null || report.values.isEmpty)
          HealthStateCard(
            state: HealthLoadState.empty,
            message: tr(context, 'healthNoResults'),
          )
        else
          _Sheet(
            children: <Widget>[
              for (final LabValue value in report.values)
                _Row(
                  icon: Icons.science_rounded,
                  color: _statusColor(value.status),
                  title: '${value.name} · ${value.valueText}',
                  detail: value.rangeText.isEmpty
                      ? tr(context, 'healthStatusNormal')
                      : value.rangeText,
                  badge: _statusLabel(context, value),
                  badgeColor: _statusColor(value.status),
                ),
            ],
          ),
        if (_nextSteps(context).isNotEmpty) ...<Widget>[
          const SizedBox(height: 18),
          _SectionTitle(tr(context, 'healthNextSteps')),
          const SizedBox(height: 10),
          _Card(
            children: <Widget>[
              for (final String step in _nextSteps(context))
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: _Bullet(step),
                ),
            ],
          ),
        ],
        const SizedBox(height: 10),
        _Note(text: tr(context, 'healthSafetyNote')),
      ],
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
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
    this.reading,
    this.onDelete,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String detail;
  final DateTime at;
  final String? badge;
  final Color? badgeColor;

  /// What to send to the analyzer when the row is tapped.
  final VitalReadingInput? reading;

  /// Deletes the reading: the account first, then the device.
  final Future<void> Function()? onDelete;
}

class MeasurementsScreen extends StatefulWidget {
  const MeasurementsScreen({
    super.key,
    this.state = HealthLoadState.ready,
    this.pressureRepository,
    this.sugarRepository,
    this.weightRepository,
    this.analyzer,
  });

  /// Forces a load state instead of reading the stores. The tests use it to
  /// draw the loading, empty and error cards; the app never passes it.
  final HealthLoadState state;
  final BloodPressureRepository? pressureRepository;
  final BloodSugarRepository? sugarRepository;
  final WeightRepository? weightRepository;

  /// The analyzer the tests hand in; the app builds the server one.
  final VitalsAnalyzer? analyzer;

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
  late final VitalsAnalyzer _analyzer =
      widget.analyzer ?? createVitalsAnalyzer();

  late HealthLoadState _listState = widget.state;
  List<BloodPressureReading> _pressures = <BloodPressureReading>[];
  List<BloodSugarReading> _sugars = <BloodSugarReading>[];
  List<WeightEntry> _weights = <WeightEntry>[];

  /// The reading the analyzer answered about, and its answer.
  VitalReadingInput? _asked;
  VitalsAssessment? _assessment;
  bool _analyzing = false;
  bool _analyzeFailed = false;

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

  /// Deletes a pressure reading: the account is asked first, and the row only
  /// leaves the screen when the account says it is gone.
  Future<void> _deletePressure(BloodPressureReading reading) async {
    if (!await _confirmDeleteReading(reading.valueText, reading.measuredAt)) {
      return;
    }
    await _applyDelete(() => _pressure.deleteReading(reading.id));
  }

  Future<void> _deleteSugar(BloodSugarReading reading) async {
    if (!await _confirmDeleteReading(
      reading.valueText,
      reading.measuredAt,
    )) {
      return;
    }
    await _applyDelete(() => _sugar.deleteReading(reading.id));
  }

  Future<bool> _confirmDeleteReading(String value, DateTime at) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(tr(context, 'deleteThisMeasurement')),
        content: Text('${appLtr(value)} · ${_when(at)}'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(tr(context, 'cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(tr(context, 'delete')),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  /// One place for the three answers the account can give.
  Future<void> _applyDelete(
    Future<VitalsDeleteOutcome> Function() delete,
  ) async {
    final VitalsDeleteOutcome outcome = await delete();
    if (!mounted) return;
    if (outcome == VitalsDeleteOutcome.failed) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(tr(context, 'healthReadingDeleteFailed')),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            tr(
              context,
              outcome == VitalsDeleteOutcome.notFound
                  ? 'healthReadingNotFound'
                  : 'healthMeasurementDeleted',
            ),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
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
          setState(() => _formError = tr(context, 'healthNeedPressureValues'));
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
          setState(() => _formError = tr(context, 'healthNeedSugarValue'));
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
          setState(() => _formError = tr(context, 'healthNeedWeightValue'));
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
          SnackBar(
            content: Text(tr(context, 'healthMeasurementSaved')),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (error) {
      AppLog.warn('lib/screens/health/health_screens.dart', error);
      if (!mounted) return;
      setState(() => _formError = tr(context, 'healthMeasurementSaveFailed'));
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
    if (day == today) {
      return trArgs(context, 'healthWhenToday', <String>[appLtr(clock)]);
    }
    if (day == today.subtract(const Duration(days: 1))) {
      return trArgs(context, 'healthWhenYesterday', <String>[appLtr(clock)]);
    }
    return '${appFormatDate(context, at)} · $clock';
  }

  /// A plain label, not a diagnosis: 120/80 reads as normal, and only a
  /// reading that is clearly above the usual range is called high.
  (String, Color) _pressureBadge(BloodPressureReading reading) {
    if (reading.systolic >= 140 || reading.diastolic >= 90) {
      return (tr(context, 'healthStatusHigh'), appPalette.red);
    }
    if (reading.systolic >= 130 || reading.diastolic >= 85) {
      return (tr(context, 'healthStatusSlightlyHigh'), appPalette.warning);
    }
    if (reading.systolic < 90 || reading.diastolic < 60) {
      return (tr(context, 'healthStatusLow'), appPalette.warning);
    }
    return (tr(context, 'healthStatusNormal'), appPalette.green);
  }

  (String, Color) _sugarBadge(BloodSugarReading reading) {
    final bool fasting = reading.context == BloodSugarContext.fasting;
    final double high = fasting ? 126 : 200;
    final double watch = fasting ? 100 : 140;
    if (reading.value >= high) return (tr(context, 'healthStatusHigh'), appPalette.red);
    if (reading.value >= watch) return (tr(context, 'healthStatusFollowUp'), appPalette.warning);
    if (reading.value < 70) return (tr(context, 'healthStatusLow'), appPalette.warning);
    return (tr(context, 'healthStatusNormal'), appPalette.green);
  }

  String _sugarContextLabel(BuildContext context, BloodSugarContext value) {
    return switch (value) {
      BloodSugarContext.fasting => tr(context, 'healthSugarFasting'),
      BloodSugarContext.afterMeal => tr(context, 'healthSugarAfterMeal'),
      BloodSugarContext.random => tr(context, 'healthSugarRandom'),
    };
  }

  List<_MeasurementItem> _items() {
    final List<_MeasurementItem> items = <_MeasurementItem>[];
    for (final BloodPressureReading reading in _pressures) {
      final (String, Color) badge = _pressureBadge(reading);
      items.add(
        _MeasurementItem(
          icon: Icons.favorite_rounded,
          color: appPalette.waterBlue,
          title: trArgs(context, 'healthPressureRow', <String>[
            appLtr(reading.valueText),
          ]),
          detail: _when(reading.measuredAt),
          at: reading.measuredAt,
          badge: badge.$1,
          badgeColor: badge.$2,
          onDelete: () => _deletePressure(reading),
          reading: VitalReadingInput.pressure(
            date: reading.measuredAt,
            systolic: reading.systolic,
            diastolic: reading.diastolic,
          ),
        ),
      );
    }
    for (final BloodSugarReading reading in _sugars) {
      final (String, Color) badge = _sugarBadge(reading);
      items.add(
        _MeasurementItem(
          icon: Icons.water_drop_rounded,
          color: appPalette.green,
          title: trArgs(context, 'healthSugarRow', <String>[
            _sugarContextLabel(context, reading.context),
            appLtr(reading.valueText),
          ]),
          detail: _when(reading.measuredAt),
          at: reading.measuredAt,
          badge: badge.$1,
          badgeColor: badge.$2,
          onDelete: () => _deleteSugar(reading),
          reading: VitalReadingInput.sugar(
            date: reading.measuredAt,
            value: reading.value,
            context: switch (reading.context) {
              BloodSugarContext.fasting => 'fasting',
              BloodSugarContext.afterMeal => 'after_meal',
              BloodSugarContext.random => 'random',
            },
          ),
        ),
      );
    }
    for (final WeightEntry entry in _weights) {
      items.add(
        _MeasurementItem(
          icon: Icons.monitor_weight_rounded,
          color: appPalette.purple,
          title: trArgs(context, 'healthWeightRow', <String>[
            appLtr(appNumber(entry.weightKg, decimals: 1)),
          ]),
          detail: _when(entry.recordedAt),
          at: entry.recordedAt,
          reading: VitalReadingInput.weight(
            date: entry.recordedAt,
            value: entry.weightKg,
          ),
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

  String get _lang =>
      Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'en';

  /// Asks the analyzer about one reading. A failure only drops the cards: the
  /// reading is already saved and the screen keeps working.
  Future<void> _interpret(VitalReadingInput reading) async {
    await _analyze(<VitalReadingInput>[reading], asked: reading);
  }

  /// The "read trend" button sends the recent history instead of one reading.
  Future<void> _interpretTrend() async {
    final List<VitalReadingInput> readings = _items()
        .map((_MeasurementItem item) => item.reading)
        .whereType<VitalReadingInput>()
        .toList(growable: false);
    if (readings.isEmpty) return;
    await _analyze(readings, asked: null);
  }

  Future<void> _analyze(
    List<VitalReadingInput> readings, {
    required VitalReadingInput? asked,
  }) async {
    setState(() {
      _analyzing = true;
      _analyzeFailed = false;
      _assessment = null;
      _asked = asked;
    });
    int? heightCm;
    try {
      final profile = await ProfileDataStore.load();
      final double? height = profile.heightCm;
      if (height != null && height > 0) heightCm = height.round();
    } catch (_) {
      heightCm = null;
    }
    try {
      final VitalsAssessment assessment = await _analyzer.analyze(
        readings: readings,
        lang: _lang,
        heightCm: heightCm,
      );
      if (!mounted) return;
      setState(() {
        _analyzing = false;
        _assessment = assessment;
        _analyzeFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _analyzing = false;
        _assessment = null;
        _analyzeFailed = true;
      });
    }
  }

  void _showTrend() {
    unawaited(_interpretTrend());
    final List<BloodPressureReading> pressures = _pressures
        .take(7)
        .toList(growable: false);
    final List<BloodSugarReading> sugars = _sugars
        .take(7)
        .toList(growable: false);
    final String pressureLine = pressures.isEmpty
        ? tr(context, 'healthNoPressureReadings')
        : 'متوسط الضغط آخر ${pressures.length} قراءة: '
              '${(pressures.map((BloodPressureReading r) => r.systolic).reduce((int a, int b) => a + b) / pressures.length).round()}'
              '/'
              '${(pressures.map((BloodPressureReading r) => r.diastolic).reduce((int a, int b) => a + b) / pressures.length).round()}';
    final String sugarLine = sugars.isEmpty
        ? tr(context, 'healthNoSugarReadings')
        : trArgs(context, 'healthSugarAverage', <String>[
            '${sugars.length}',
            appLtr(
              '${(sugars.map((BloodSugarReading r) => r.value).reduce((double a, double b) => a + b) / sugars.length).toStringAsFixed(0)} '
              '${tr(context, 'healthUnitMgDl')}',
            ),
          ]);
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
              tr(context, 'healthTrendTitle'),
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
            SizedBox(height: 10),
            Text(
              tr(context, 'healthSafetyNote'),
              style: TextStyle(color: appPalette.muted, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    final bool missingPressure = !_hasPressureToday();
    final bool missingSugar = !_hasSugarToday();
    return _page(context, tr(context, 'healthMeasurementsTitle'), tr(context, 'healthMeasurementsSubtitle'), <Widget>[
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
              SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      tr(context, 'healthTodayMissing'),
                      style: TextStyle(
                        color: appPalette.accent,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      missingSugar
                          ? tr(context, 'healthNoSugarToday')
                          : tr(context, 'healthNoPressureToday'),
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
        SizedBox(height: 12),
      ],
      _Card(
        children: <Widget>[
          _Label(tr(context, 'healthTypeLabel')),
          _Segmented(
            options: <String>[tr(context, 'healthTypePressure'), tr(context, 'healthTypeSugar'), tr(context, 'healthTypeWeight')],
            selected: _type,
            onSelected: (int index) => setState(() {
              _type = index;
              _formError = null;
            }),
          ),
          SizedBox(height: 12),
          _Label(tr(context, 'healthDateLabel')),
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
                      _Label(tr(context, 'healthSystolic')),
                      _TextField(
                        controller: _systolic,
                        hint: '120',
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _Label(tr(context, 'healthDiastolic')),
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
            SizedBox(height: 12),
            _Label(tr(context, 'healthPulseOptional')),
            _TextField(
              controller: _pulse,
              hint: '72',
              keyboardType: TextInputType.number,
            ),
          ] else if (_type == 1) ...<Widget>[
            _Label(tr(context, 'healthSugarValueLabel')),
            _TextField(
              controller: _sugarValue,
              hint: '96',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            SizedBox(height: 12),
            _Label(tr(context, 'healthTimeLabel')),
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
            _Label(tr(context, 'healthWeightKgLabel')),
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
          SizedBox(height: 13),
          _PrimaryButton(
            label: tr(context, 'healthSaveMeasurement'),
            icon: Icons.check_rounded,
            busy: _saving,
            onPressed: _save,
          ),
        ],
      ),
      SizedBox(height: 10),
      _GhostButton(
        label: tr(context, 'healthReadTrend'),
        icon: Icons.auto_awesome_rounded,
        onPressed: _showTrend,
      ),
      SizedBox(height: 18),
      _SectionTitle(tr(context, 'healthLastMeasurements')),
      const SizedBox(height: 10),
      if (_listState != HealthLoadState.ready)
        HealthStateCard(
          state: _listState,
          onRetry: _load,
          message: _listState == HealthLoadState.empty
              ? tr(context, 'healthNoMeasurements')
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
                onTap: item.reading == null
                    ? null
                    : () => unawaited(_interpret(item.reading!)),
                onDelete: item.onDelete == null
                    ? null
                    : () => unawaited(item.onDelete!()),
              ),
          ],
        ),
      if (_listState == HealthLoadState.ready && _items().isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            tr(context, 'healthVitalsTapHint'),
            style: TextStyle(color: appPalette.muted, fontSize: 12),
          ),
        ),
      if (_analyzing || _assessment != null || _analyzeFailed) ...<Widget>[
        const SizedBox(height: 14),
        _VitalsCard(
          analyzing: _analyzing,
          failed: _analyzeFailed,
          assessment: _assessment,
          onRetry: _asked == null
              ? () => unawaited(_interpretTrend())
              : () => unawaited(_interpret(_asked!)),
        ),
      ],
      SizedBox(height: 14),
      _Note(text: tr(context, 'healthSafetyNote')),
    ]);
  }
}

/// What the analyzer said about a reading: category, advice, and a warning
/// when the reading needs a doctor now.
class _VitalsCard extends StatelessWidget {
  const _VitalsCard({
    required this.analyzing,
    required this.failed,
    required this.assessment,
    required this.onRetry,
  });

  final bool analyzing;
  final bool failed;
  final VitalsAssessment? assessment;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    final bool arabic =
        Localizations.localeOf(context).languageCode == 'ar';
    final VitalsAssessment? data = assessment;
    final String headline = arabic ? (data?.headlineAr ?? '') : (data?.headlineEn ?? '');
    final List<String> attention = arabic
        ? (data?.attentionAr ?? const <String>[])
        : (data?.attentionEn ?? const <String>[]);
    final String category = arabic
        ? (data?.categoryAr ?? '')
        : (data?.categoryEn ?? '');
    final String summary = arabic
        ? (data?.summaryAr ?? '')
        : (data?.summaryEn ?? '');
    final Color severityColor = switch (data?.severity) {
      'high' || 'severe' || 'critical' => appPalette.red,
      'medium' || 'moderate' || 'watch' => appPalette.warning,
      _ => appPalette.green,
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appPalette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: appPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.auto_awesome_rounded, size: 18, color: appPalette.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr(context, 'healthVitalsTitle'),
                  style: TextStyle(
                    color: appPalette.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (data != null && category.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: appPalette.tint(severityColor),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    category,
                    style: TextStyle(
                      color: severityColor,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (analyzing)
            Row(
              children: <Widget>[
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tr(context, 'healthVitalsLoading'),
                    style: TextStyle(color: appPalette.muted, fontSize: 13),
                  ),
                ),
              ],
            )
          else if (failed)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  tr(context, 'healthVitalsFailed'),
                  style: TextStyle(color: appPalette.muted, fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 8),
                _GhostButton(
                  label: tr(context, 'healthVitalsRetry'),
                  icon: Icons.refresh_rounded,
                  onPressed: onRetry,
                ),
              ],
            )
          else if (data != null) ...<Widget>[
            if (headline.isNotEmpty)
              Text(
                headline,
                style: TextStyle(
                  color: appPalette.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  height: 1.5,
                ),
              ),
            if (summary.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                summary,
                style: TextStyle(color: appPalette.muted, fontSize: 13, height: 1.6),
              ),
            ],
            if (attention.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                tr(context, 'healthVitalsAdvice'),
                style: TextStyle(
                  color: appPalette.text,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              for (final String line in attention)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.only(top: 6, right: 6, left: 2),
                        child: Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: appPalette.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          line,
                          style: TextStyle(
                            color: appPalette.text,
                            fontSize: 13,
                            height: 1.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            if (data.needsDoctorNow) ...<Widget>[
              const SizedBox(height: 10),
              _Note(
                text: tr(context, 'healthVitalsDoctorNow'),
                icon: Icons.warning_amber_rounded,
              ),
            ],
          ],
        ],
      ),
    );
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
  List<String> _suggestions(BuildContext context, MedicalHistoryGroup group) {
    return switch (group) {
      MedicalHistoryGroup.allergies => <String>[
        tr(context, 'healthDemoPenicillin'),
        tr(context, 'healthDemoPeanut'),
        tr(context, 'healthDemoAspirin'),
        tr(context, 'healthDemoPollen'),
        tr(context, 'healthDemoNuts'),
      ],
      MedicalHistoryGroup.conditions => <String>[
        tr(context, 'healthDemoHypertension'),
        tr(context, 'healthDemoDiabetes'),
        tr(context, 'healthDemoAsthma'),
        tr(context, 'healthDemoAnemia'),
        tr(context, 'healthDemoThyroid'),
      ],
      MedicalHistoryGroup.surgeries => <String>[
        tr(context, 'healthDemoAppendix'),
        tr(context, 'healthDemoCartilage'),
        tr(context, 'healthDemoEyes'),
        tr(context, 'healthDemoHernia'),
      ],
      MedicalHistoryGroup.family => <String>[
        tr(context, 'healthDemoDiabetes'),
        tr(context, 'healthDemoBloodPressure'),
        tr(context, 'healthDemoHeart'),
        tr(context, 'healthDemoCancer'),
        tr(context, 'healthDemoKidney'),
      ],
    };
  }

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
          SnackBar(
            content: Text(tr(context, 'healthHistorySaveFailed')),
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
      tr(context, 'healthHistoryTitle'),
      tr(context, 'healthHistorySubtitle'),
      <Widget>[
        if (_listState == HealthLoadState.loading ||
            _listState == HealthLoadState.error)
          HealthStateCard(state: _listState, onRetry: _load)
        else ...<Widget>[
          if (_listState == HealthLoadState.empty) ...<Widget>[
            HealthStateCard(
              state: HealthLoadState.empty,
              message: tr(context, 'healthNoHistoryItems'),
            ),
            const SizedBox(height: 10),
          ],
          for (final MedicalHistoryGroup group in MedicalHistoryGroup.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _HistoryCard(
                group: group,
                items: _history.of(group),
                suggestions: _suggestions(context, group),
                onAdd: (String text) =>
                    _change(_history.withAdded(group, text)),
                onRemove: (String text) =>
                    _change(_history.withRemoved(group, text)),
              ),
            ),
        ],
        SizedBox(height: 4),
        _Note(text: tr(context, 'healthSafetyNote')),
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

  (IconData, String, String) _lookup(BuildContext context) {
    return switch (widget.group) {
      MedicalHistoryGroup.allergies => (
        Icons.warning_amber_rounded,
        tr(context, 'healthAllergies'),
        tr(context, 'healthAddAllergy'),
      ),
      MedicalHistoryGroup.conditions => (
        Icons.monitor_heart_rounded,
        tr(context, 'healthChronic'),
        tr(context, 'healthAddChronic'),
      ),
      MedicalHistoryGroup.surgeries => (
        Icons.local_hospital_rounded,
        tr(context, 'healthSurgeries'),
        tr(context, 'healthAddSurgery'),
      ),
      MedicalHistoryGroup.family => (
        Icons.groups_rounded,
        tr(context, 'healthFamily'),
        tr(context, 'healthAddFamily'),
      ),
    };
  }

  void _add(String text) {
    if (text.trim().isEmpty) return;
    widget.onAdd(text);
    _controller.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    final (IconData icon, String title, String hint) = _lookup(context);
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
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: appPalette.text,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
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
                child: Text(
                  tr(context, 'healthAdd'),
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
        () => _formError = tr(context, 'healthNeedMedicationFields'),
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
          SnackBar(
            content: Text(tr(context, 'healthMedicationAdded')),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (error) {
      AppLog.warn('lib/screens/health/health_screens.dart', error);
      if (!mounted) return;
      setState(() => _formError = tr(context, 'healthMedicationSaveFailed'));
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
            content: Text(
              trArgs(context, 'healthDoseLogged', <String>[
                appLtr(_clock(time)),
              ]),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (error) {
      AppLog.warn('lib/screens/health/health_screens.dart', error);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(tr(context, 'healthDoseSaveFailed')),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  Future<void> _delete(Medication medication) async {
    final bool confirmed = await appConfirmDestructive(
      context,
      title: tr(context, 'healthDeleteMedication'),
            message: trArgs(
              context,
              'healthDeleteMedicationBody',
              <String>[medication.name],
            ),
      confirmLabel: tr(context, 'healthDelete'),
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
          SnackBar(
            content: Text(tr(context, 'healthDeleteMedicationFailed')),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  /// "دواء واحد" / "دواءان" / "3 أدوية" / "11 دواءً".
  String _countLabel(int count) {
    if (count == 1) return tr(context, 'healthMedCountOne');
    if (count == 2) return tr(context, 'healthMedCountTwo');
    if (count <= 10) {
      return trArgs(context, 'healthMedCountMany', <String>['$count']);
    }
    return trArgs(context, 'healthMedCountFew', <String>['$count']);
  }

  String _detail(Medication medication) {
    final String base = medication.detailText(_clock);
    final int taken = medication.takenToday(DateTime.now());
    if (taken == 0) return base;
    return trArgs(context, 'healthMedicationDetailTaken', <String>[
      base,
      '$taken',
      '${medication.times.length}',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    return _page(
      context,
      tr(context, 'healthMedsTitle'),
      trArgs(context, 'healthMedsSubtitle', <String>[
        _countLabel(_medications.length),
      ]),
      <Widget>[
        _Card(
          children: <Widget>[
            _Label(tr(context, 'healthMedicationLabel')),
            _TextField(controller: _name, hint: tr(context, 'healthMedicationHint')),
            SizedBox(height: 11),
            _Label(tr(context, 'healthDoseLabel')),
            _TextField(controller: _dose, hint: tr(context, 'healthDoseExample')),
            SizedBox(height: 11),
            _Label(tr(context, 'healthTimesLabel')),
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
                  label: tr(context, 'healthAddTime'),
                  icon: Icons.add_rounded,
                  onTap: _addTime,
                ),
              ],
            ),
            SizedBox(height: 11),
            _Label(tr(context, 'healthNoteLabel')),
            _TextField(controller: _note, hint: tr(context, 'healthNoteExample')),
            if (_formError != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                _formError!,
                style: TextStyle(color: appPalette.red, fontSize: 11.5),
              ),
            ],
            SizedBox(height: 13),
            _PrimaryButton(
              label: tr(context, 'healthAddMedication'),
              icon: Icons.add_rounded,
              busy: _saving,
              onPressed: _add,
            ),
          ],
        ),
        SizedBox(height: 18),
        _SectionTitle(tr(context, 'healthYourMedications')),
        const SizedBox(height: 10),
        if (_listState != HealthLoadState.ready)
          HealthStateCard(
            state: _listState,
            onRetry: _load,
            message: _listState == HealthLoadState.empty
                ? tr(context, 'healthNoMedications')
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
        SizedBox(height: 14),
        _Note(text: tr(context, 'healthSafetyNote')),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 5. Drug guide
// ---------------------------------------------------------------------------

class DrugGuideScreen extends StatefulWidget {
  const DrugGuideScreen({super.key, this.repository});

  /// The guide the tests hand in; the app builds the server one.
  final MedicineGuideRepository? repository;

  @override
  State<DrugGuideScreen> createState() => _DrugGuideScreenState();
}

class _DrugGuideScreenState extends State<DrugGuideScreen> {
  late final MedicineGuideRepository _repository =
      widget.repository ?? createMedicineGuideRepository();

  final TextEditingController _query = TextEditingController();

  /// The topics the service lists. Empty means the built-in chips stay.
  List<MedicineTopic> _topics = <MedicineTopic>[];
  MedicineGuideResult? _result;
  bool _asking = false;
  String _errorText = '';
  String _askedQuery = '';

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
    unawaited(_loadTopics());
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  String get _lang =>
      Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'en';

  bool get _canAsk => _query.text.trim().length >= 2;

  /// The chips come from the service; a failure leaves the built-in topics.
  Future<void> _loadTopics() async {
    try {
      final List<MedicineTopic> topics = await _repository.topics();
      if (!mounted || topics.isEmpty) return;
      setState(() => _topics = topics);
    } catch (_) {
      // The screen keeps the topics it shipped with.
    }
  }

  Future<void> _ask(String raw) async {
    final String query = raw.trim();
    if (query.length < 2) return;
    setState(() {
      _asking = true;
      _errorText = '';
      _result = null;
      _askedQuery = query;
    });
    try {
      final MedicineGuideResult result = await _repository.guide(
        query: query,
        lang: _lang,
      );
      if (!mounted) return;
      setState(() {
        _asking = false;
        _result = result;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _asking = false;
        _result = null;
        _errorText = _errorMessage(error);
      });
    }
  }

  /// Says what actually went wrong, so a signed-out session and a dead
  /// network do not look the same to the person holding the phone.
  String _errorMessage(Object error) {
    if (error is ApiException) {
      return switch (error.failure) {
        ApiFailure.unauthorized => tr(context, 'healthGuideSession'),
        ApiFailure.forbidden => tr(context, 'healthGuideForbidden'),
        ApiFailure.network => tr(context, 'healthGuideNetwork'),
        ApiFailure.timeout => tr(context, 'healthGuideTimeout'),
        _ => error.messages.isNotEmpty
            ? error.messages.first
            : tr(context, 'healthGuideFailed'),
      };
    }
    return tr(context, 'healthGuideFailed');
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    return _page(
      context,
      tr(context, 'healthGuideTitle'),
      tr(context, 'healthGuideSubtitle'),
      <Widget>[
        _Card(
          children: <Widget>[
            _TextField(
              controller: _query,
              hint: tr(context, 'healthGuideHint'),
              onSubmitted: _canAsk ? _ask : null,
            ),
            const SizedBox(height: 11),
            _PrimaryButton(
              label: tr(context, 'healthShowOptions'),
              icon: Icons.search_rounded,
              busy: _asking,
              onPressed: _canAsk ? () => unawaited(_ask(_query.text)) : null,
            ),
          ],
        ),
        SizedBox(height: 18),
        _SectionTitle(tr(context, 'healthTopics')),
        SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            if (_topics.isEmpty) ...<Widget>[
              _Chip(
                label: tr(context, 'healthTopicCold'),
                onTap: () => _tapTopic(tr(context, 'healthTopicCold')),
              ),
              _Chip(
                label: tr(context, 'healthTopicHeadache'),
                onTap: () => _tapTopic(tr(context, 'healthTopicHeadache')),
              ),
              _Chip(
                label: tr(context, 'healthTopicCramps'),
                onTap: () => _tapTopic(tr(context, 'healthTopicCramps')),
              ),
              _Chip(
                label: tr(context, 'healthTopicAllergy'),
                onTap: () => _tapTopic(tr(context, 'healthTopicAllergy')),
              ),
              _Chip(
                label: tr(context, 'healthTopicBackPain'),
                onTap: () => _tapTopic(tr(context, 'healthTopicBackPain')),
              ),
              _Chip(
                label: tr(context, 'healthTopicNervePain'),
                onTap: () => _tapTopic(tr(context, 'healthTopicNervePain')),
              ),
              _Chip(
                label: tr(context, 'healthTopicVitaminC'),
                onTap: () => _tapTopic(tr(context, 'healthTopicVitaminC')),
              ),
            ] else
              for (final MedicineTopic topic in _topics)
                _Chip(
                  label: _arabic
                      ? (topic.titleAr.isEmpty ? topic.titleEn : topic.titleAr)
                      : (topic.titleEn.isEmpty ? topic.titleAr : topic.titleEn),
                  onTap: () => _tapTopic(
                    _arabic
                        ? (topic.titleAr.isEmpty
                              ? topic.titleEn
                              : topic.titleAr)
                        : (topic.titleEn.isEmpty
                              ? topic.titleAr
                              : topic.titleEn),
                  ),
                ),
          ],
        ),
        if (_asking) ...<Widget>[
          const SizedBox(height: 18),
          _GuideStateCard(
            icon: Icons.hourglass_bottom_rounded,
            text: tr(context, 'healthGuideAsking'),
            busy: true,
          ),
        ] else if (_errorText.isNotEmpty) ...<Widget>[
          const SizedBox(height: 18),
          _GuideStateCard(
            icon: Icons.cloud_off_rounded,
            text: _errorText,
            actionLabel: tr(context, 'healthGuideRetry'),
            onAction: () => unawaited(_ask(_askedQuery)),
          ),
        ] else if (_result != null)
          ..._answerCards(context, _result!),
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
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tr(context, 'healthGuideNote'),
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
      ],
    );
  }

  bool get _arabic => Localizations.localeOf(context).languageCode == 'ar';

  void _tapTopic(String label) {
    _query.text = label;
    unawaited(_ask(label));
  }

  List<Widget> _answerCards(BuildContext context, MedicineGuideResult result) {
    final List<Widget> cards = <Widget>[];
    if (result.isReferral) {
      cards.add(const SizedBox(height: 18));
      cards.add(
        _GuideStateCard(
          icon: Icons.medical_services_outlined,
          text: _arabic
              ? _firstText(<String>[
                  result.referralAr,
                  result.doctorAdviceAr,
                ], tr(context, 'healthGuideReferral'))
              : _firstText(<String>[
                  result.referralEn,
                  result.doctorAdviceEn,
                ], tr(context, 'healthGuideReferral')),
        ),
      );
      return cards;
    }
    if (!result.hasOptions) {
      cards.add(const SizedBox(height: 18));
      cards.add(
        _GuideStateCard(
          icon: Icons.search_off_rounded,
          text: _firstText(
            _arabic
                ? <String>[result.messageAr]
                : <String>[result.messageEn],
            tr(context, 'healthGuideNoMatch'),
          ),
        ),
      );
      if (result.suggestions.isNotEmpty) {
        cards.add(const SizedBox(height: 10));
        cards.add(
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final MedicineTopic topic in result.suggestions.take(8))
                _Chip(
                  label: _arabic
                      ? (topic.titleAr.isEmpty ? topic.titleEn : topic.titleAr)
                      : (topic.titleEn.isEmpty ? topic.titleAr : topic.titleEn),
                  onTap: () => _tapTopic(
                    _arabic
                        ? (topic.titleAr.isEmpty
                              ? topic.titleEn
                              : topic.titleAr)
                        : (topic.titleEn.isEmpty
                              ? topic.titleAr
                              : topic.titleEn),
                  ),
                ),
            ],
          ),
        );
      }
      return cards;
    }

    if (result.match == 'closest') {
      final String note = _arabic ? result.matchNoteAr : result.matchNoteEn;
      if (note.isNotEmpty) {
        cards.add(const SizedBox(height: 18));
        cards.add(_GuideStateCard(icon: Icons.info_outline_rounded, text: note));
      }
    }
    for (final MedicineNeed need in result.needs) {
      cards.add(const SizedBox(height: 14));
      cards.add(_MedicineNeedCard(need: need, arabic: _arabic));
    }
    final String safety = _arabic ? result.safetyAr : result.safetyEn;
    if (safety.isNotEmpty) {
      cards.add(const SizedBox(height: 14));
      cards.add(_GuideStateCard(icon: Icons.shield_outlined, text: safety));
    }
    return cards;
  }

  String _firstText(List<String> values, String fallback) {
    for (final String value in values) {
      if (value.trim().isNotEmpty) return value;
    }
    return fallback;
  }
}

/// One card of the guide's answer, or the state the screen is in.
class _GuideStateCard extends StatelessWidget {
  const _GuideStateCard({
    required this.icon,
    required this.text,
    this.busy = false,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String text;
  final bool busy;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appPalette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: appPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (busy)
                const Padding(
                  padding: EdgeInsets.only(top: 2, right: 2, left: 2),
                  child: SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                Icon(icon, size: 18, color: appPalette.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    color: appPalette.text,
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
              ),
            ],
          ),
          if (actionLabel != null && onAction != null) ...<Widget>[
            const SizedBox(height: 10),
            _GhostButton(
              label: actionLabel!,
              icon: Icons.refresh_rounded,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

/// A need and the options the guide lists for it.
class _MedicineNeedCard extends StatelessWidget {
  const _MedicineNeedCard({required this.need, required this.arabic});

  final MedicineNeed need;
  final bool arabic;

  String _pick(String ar, String en) {
    if (arabic) return ar.isEmpty ? en : ar;
    return en.isEmpty ? ar : en;
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    final String title = _pick(need.titleAr, need.titleEn);
    final List<String> doctorIf = arabic ? need.doctorIfAr : need.doctorIfEn;
    final String note = _pick(need.noteAr, need.noteEn);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appPalette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: appPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              color: appPalette.text,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (note.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              note,
              style: TextStyle(
                color: appPalette.muted,
                fontSize: 12.5,
                height: 1.6,
              ),
            ),
          ],
          for (final MedicineOption option in need.options) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: appPalette.fieldFill,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          _pick(option.genericAr, option.genericEn),
                          style: TextStyle(
                            color: appPalette.text,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (option.formAr.isNotEmpty || option.formEn.isNotEmpty)
                        Text(
                          _pick(option.formAr, option.formEn),
                          style: TextStyle(
                            color: appPalette.muted,
                            fontSize: 11.5,
                          ),
                        ),
                    ],
                  ),
                  if (option.usesAr.isNotEmpty || option.usesEn.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      _pick(option.usesAr, option.usesEn),
                      style: TextStyle(
                        color: appPalette.text,
                        fontSize: 12.5,
                        height: 1.6,
                      ),
                    ),
                  ],
                  if (option.brands.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      trArgs(context, 'healthGuideBrands', <String>[
                        option.brands.join('، '),
                      ]),
                      style: TextStyle(
                        color: appPalette.muted,
                        fontSize: 11.5,
                        height: 1.5,
                      ),
                    ),
                  ],
                  if (option.cautionsAr.isNotEmpty ||
                      option.cautionsEn.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      _pick(option.cautionsAr, option.cautionsEn),
                      style: TextStyle(
                        color: appPalette.warning,
                        fontSize: 11.5,
                        height: 1.6,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (doctorIf.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              tr(context, 'healthGuideDoctorIf'),
              style: TextStyle(
                color: appPalette.text,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            for (final String line in doctorIf)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '• $line',
                  style: TextStyle(
                    color: appPalette.text,
                    fontSize: 12.5,
                    height: 1.6,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
