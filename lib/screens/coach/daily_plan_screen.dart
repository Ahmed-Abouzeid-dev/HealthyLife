import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../models/daily_plan.dart';
import '../../models/nutrition_models.dart';
import '../../models/water_entry.dart';
import '../../services/api/api_exception.dart';
import '../../services/daily_plan_repository.dart';
import '../../services/nutrition_repository.dart';
import '../../services/profile_data_store.dart';
import '../../services/repositories.dart';
import '../../services/water_repository.dart';
import '../../widgets/app_page_header.dart';
import '../profile/personal_information_screen.dart';

/// The profile is not filled enough to plan anything. Guessing a weight here
/// would put a calorie target on a number nobody entered.
class _MissingProfile implements Exception {
  const _MissingProfile();
}

/// Today's plan: what is left against the target, and one dish that fits.
///
/// Everything shown here comes from the service or from the day's own log. The
/// screen sends the numbers it already has, so the plan matches what the app
/// shows elsewhere and nothing is counted twice.
class DailyPlanScreen extends StatefulWidget {
  const DailyPlanScreen({
    super.key,
    this.repository,
    this.nutritionRepository,
    this.waterRepository,
  });

  final DailyPlanRepository? repository;
  final NutritionRepository? nutritionRepository;
  final WaterRepository? waterRepository;

  /// The route, so an entry point only has to push it.
  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const DailyPlanScreen());

  @override
  State<DailyPlanScreen> createState() => _DailyPlanScreenState();
}

class _DailyPlanScreenState extends State<DailyPlanScreen> {
  late final DailyPlanRepository _repository =
      widget.repository ?? createDailyPlanRepository();
  late final NutritionRepository _nutrition =
      widget.nutritionRepository ?? createNutritionRepository();
  late final WaterRepository _water =
      widget.waterRepository ?? createWaterRepository();

  DailyPlan? _plan;
  bool _loading = true;
  bool _missingProfile = false;
  String _error = '';

  bool get _isArabic =>
      Localizations.localeOf(context).languageCode.toLowerCase() == 'ar';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  /// Today's totals from the app's own log, so the plan is about this day.
  Future<DailyPlanInput> _input() async {
    final ProfileData profile = await ProfileDataStore.load();
    final DateTime today = DateTime.now();
    final List<NutritionLogEntry> entries = await _nutrition.getEntriesForDate(
      today,
    );
    double kcal = 0;
    double protein = 0;
    double carbs = 0;
    double fat = 0;
    for (final NutritionLogEntry entry in entries) {
      final NutritionValues values = entry.nutrientsSnapshot;
      kcal += values.caloriesKcal ?? 0;
      protein += values.proteinG ?? 0;
      carbs += values.carbsG ?? 0;
      fat += values.fatG ?? 0;
    }
    double waterMl = 0;
    for (final WaterEntry entry in await _water.getEntries()) {
      if (entry.dateTime.year == today.year &&
          entry.dateTime.month == today.month &&
          entry.dateTime.day == today.day) {
        waterMl += entry.amountMl;
      }
    }
    final int? goalMl = await _water.getDailyGoalMlFor(today);

    final DateTime? born = DateTime.tryParse(profile.dateOfBirth.trim());
    final double? weight = profile.currentWeightKg;
    final double? height = profile.heightCm;
    final String? gender = profile.gender?.trim().toLowerCase();
    if (weight == null ||
        weight <= 0 ||
        height == null ||
        height <= 0 ||
        born == null ||
        (gender != 'male' && gender != 'female')) {
      // No invented numbers: a plan built on a guessed weight is a calorie
      // target the person never asked for.
      throw const _MissingProfile();
    }
    int age = today.year - born.year;
    if (today.month < born.month ||
        (today.month == born.month && today.day < born.day)) {
      age -= 1;
    }
    if (age < 14 || age > 100) throw const _MissingProfile();

    return DailyPlanInput(
      weightKg: weight,
      heightCm: height,
      ageYears: age,
      sex: gender!,
      // The activity level and the goal have defaults on the service, so a
      // missing one is not a reason to stop; they are the person's own picks
      // when they are there.
      activityLevel: switch (profile.activityLevel?.toLowerCase()) {
        'low' => 'light',
        'high' => 'active',
        _ => 'moderate',
      },
      goal: switch (profile.goal?.toLowerCase()) {
        'maintain' => 'maintain',
        'gain' => 'gain',
        _ => 'lose',
      },
      waterTargetMl: goalMl?.toDouble(),
      loggedKcal: kcal,
      loggedProteinG: protein,
      loggedCarbsG: carbs,
      loggedFatG: fat,
      loggedWaterMl: waterMl,
      loggedMeals: entries.length,
      day: '${today.year.toString().padLeft(4, '0')}-'
          '${today.month.toString().padLeft(2, '0')}-'
          '${today.day.toString().padLeft(2, '0')}',
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
      _missingProfile = false;
    });
    try {
      final DailyPlan plan = await _repository.plan(await _input());
      if (!mounted) return;
      setState(() {
        _loading = false;
        _plan = plan;
      });
    } on _MissingProfile {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _missingProfile = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _messageFor(error);
      });
    }
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const PersonalInformationScreen(),
      ),
    );
    if (!mounted) return;
    await _load();
  }

  String _messageFor(Object error) {
    if (error is ApiException) {
      return switch (error.failure) {
        ApiFailure.unauthorized => tr(context, 'healthGuideSession'),
        ApiFailure.forbidden => tr(context, 'healthGuideForbidden'),
        ApiFailure.network => tr(context, 'healthGuideNetwork'),
        ApiFailure.timeout => tr(context, 'healthGuideTimeout'),
        _ => tr(context, 'dailyPlanFailed'),
      };
    }
    return tr(context, 'dailyPlanFailed');
  }

  String _num(double value) => '${value.round()}';

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    return Scaffold(
      backgroundColor: appPalette.background,
      appBar: AppPageHeader(
        title: tr(context, 'dailyPlanTitle'),
        subtitle: tr(context, 'dailyPlanSubtitle'),
      ),
      body: SafeArea(
        top: false,
        child: _loading
            ? Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: appPalette.accent,
                  ),
                ),
              )
            : _missingProfile
            ? ListView(
                padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 24),
                children: <Widget>[
                  _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          tr(context, 'dailyPlanMissingProfile'),
                          style: TextStyle(
                            color: appPalette.text,
                            fontSize: 13,
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextButton.icon(
                          onPressed: _openProfile,
                          icon: const Icon(Icons.person_outline_rounded, size: 18),
                          label: Text(tr(context, 'dailyPlanOpenProfile')),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : _error.isNotEmpty
            ? ListView(
                padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 24),
                children: <Widget>[
                  _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _error,
                          style: TextStyle(
                            color: appPalette.text,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextButton.icon(
                          onPressed: _load,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: Text(tr(context, 'healthGuideRetry')),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : _body(_plan!),
      ),
    );
  }

  Widget _body(DailyPlan plan) {
    final bool arabic = _isArabic;
    final String message = plan.message(arabic: arabic);
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 24),
      children: <Widget>[
        _card(
          child: Text(
            message.isEmpty ? tr(context, 'dailyPlanNoLog') : message,
            style: TextStyle(
              color: appPalette.text,
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ),
        if (plan.hasLog) ...<Widget>[
          const SizedBox(height: 12),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _title(tr(context, 'dailyPlanTargets')),
                _line(tr(context, 'dailyPlanKcal'), _num(plan.targetKcal)),
                _line(
                  tr(context, 'dailyPlanProtein'),
                  '${_num(plan.targetProteinG)} ${tr(context, 'dailyPlanGrams')}',
                ),
                _line(
                  tr(context, 'dailyPlanCarbs'),
                  '${_num(plan.targetCarbsG)} ${tr(context, 'dailyPlanGrams')}',
                ),
                _line(
                  tr(context, 'dailyPlanFat'),
                  '${_num(plan.targetFatG)} ${tr(context, 'dailyPlanGrams')}',
                ),
              ],
            ),
          ),
          if (plan.remainingKcal != null) ...<Widget>[
            const SizedBox(height: 12),
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _title(tr(context, 'dailyPlanRemaining')),
                  _line(tr(context, 'dailyPlanKcal'), _num(plan.remainingKcal!)),
                  _line(
                    tr(context, 'dailyPlanProtein'),
                    '${_num(plan.remainingProteinG ?? 0)} '
                        '${tr(context, 'dailyPlanGrams')}',
                  ),
                  if (plan.remainingWaterMl != null)
                    _line(
                      tr(context, 'dailyPlanWater'),
                      '${_num(plan.remainingWaterMl!)} '
                          '${tr(context, 'dailyPlanMl')}',
                    ),
                ],
              ),
            ),
          ],
          if (plan.hasSuggestion) ...<Widget>[
            const SizedBox(height: 12),
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _title(tr(context, 'dailyPlanSuggestion')),
                  const SizedBox(height: 6),
                  Text(
                    '${plan.suggestionName(arabic: arabic)} · '
                    '${_num(plan.suggestionGrams)} '
                    '${tr(context, 'dailyPlanGrams')}',
                    style: TextStyle(
                      color: appPalette.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (plan.suggestionReason(arabic: arabic).isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      plan.suggestionReason(arabic: arabic),
                      style: TextStyle(
                        color: appPalette.muted,
                        fontSize: 12.5,
                        height: 1.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
        if (plan.disclaimer.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          _card(
            child: Text(
              plan.disclaimer,
              style: TextStyle(
                color: appPalette.muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _title(String text) => Padding(
    padding: const EdgeInsetsDirectional.only(bottom: 8),
    child: Text(
      text,
      style: TextStyle(
        color: appPalette.text,
        fontSize: 13,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _line(String label, String value) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: appPalette.muted, fontSize: 12.5),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: appPalette.text,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: appPalette.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: appPalette.border),
    ),
    child: child,
  );
}
