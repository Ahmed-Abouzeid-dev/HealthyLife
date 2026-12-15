import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_strings.dart';
import '../../models/water_prediction.dart';
import '../../services/profile_data_store.dart';
import '../../services/repositories.dart';
import '../../services/water_prediction_repository.dart';
import 'water_ui.dart';
import '../../app/app_palette.dart';

/// The drinking-water target the AI service works out for this person.
///
/// It sits inside the water screen as one more card: the target, the range it
/// comes in, and a line saying what it is built on. No weight in the profile
/// means no call and no number, because a target from a guessed weight is a
/// number the person never asked for.
class WaterPredictionCard extends StatefulWidget {
  const WaterPredictionCard({super.key, this.repository});

  /// The prediction the tests hand in; the app builds the server one.
  final WaterPredictionRepository? repository;

  @override
  State<WaterPredictionCard> createState() => _WaterPredictionCardState();
}

class _WaterPredictionCardState extends State<WaterPredictionCard> {
  late final WaterPredictionRepository _repository =
      widget.repository ?? createWaterPredictionRepository();

  WaterPrediction? _prediction;
  bool _loading = true;
  bool _missingProfile = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
      _missingProfile = false;
    });
    WaterPredictionInput input;
    try {
      final ProfileData profile = await ProfileDataStore.load();
      final double? weight = profile.currentWeightKg;
      final double? height = profile.heightCm;
      final DateTime? born = DateTime.tryParse(profile.dateOfBirth.trim());
      final String? gender = profile.gender?.trim().toLowerCase();
      if (weight == null ||
          weight <= 0 ||
          born == null ||
          (gender != 'male' && gender != 'female')) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _missingProfile = true;
        });
        return;
      }
      final DateTime now = DateTime.now();
      int age = now.year - born.year;
      if (now.month < born.month ||
          (now.month == born.month && now.day < born.day)) {
        age -= 1;
      }
      input = WaterPredictionInput(
        weightKg: weight,
        ageYears: age,
        sex: gender!,
        heightCm: height != null && height > 0 ? height : null,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _missingProfile = true;
      });
      return;
    }

    try {
      final WaterPrediction prediction = await _repository.predict(input);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _prediction = prediction;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = tr(context, 'waterTargetFailed');
      });
    }
  }

  String _litres(double value) => value.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    return WaterCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.opacity_rounded, size: 18, color: waterBlue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr(context, 'waterDailyTarget'),
                  style: TextStyle(
                    color: waterText,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_loading)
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
                    tr(context, 'waterTargetLoading'),
                    style: TextStyle(color: waterMuted, fontSize: 12.5),
                  ),
                ),
              ],
            )
          else if (_missingProfile)
            Text(
              tr(context, 'waterTargetMissingProfile'),
              style: TextStyle(color: waterMuted, fontSize: 12.5, height: 1.5),
            )
          else if (_error.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  _error,
                  style: TextStyle(color: waterMuted, fontSize: 12.5),
                ),
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(tr(context, 'healthGuideRetry')),
                ),
              ],
            )
          else if (_prediction != null) ...<Widget>[
            Text(
              trArgs(context, 'waterTargetLitres', <String>[
                _litres(_prediction!.drinkingWaterL),
              ]),
              style: TextStyle(
                color: waterText,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (_prediction!.rangeHighL > 0) ...<Widget>[
              const SizedBox(height: 2),
              Text(
                trArgs(context, 'waterTargetRange', <String>[
                  _litres(_prediction!.rangeLowL),
                  _litres(_prediction!.rangeHighL),
                ]),
                style: TextStyle(color: waterMuted, fontSize: 12.5),
              ),
            ],
            if (!_prediction!.ok && _prediction!.cautions.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                _prediction!.cautions.first,
                style: TextStyle(color: waterMuted, fontSize: 12, height: 1.5),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              tr(context, 'waterTargetNote'),
              style: TextStyle(color: waterMuted, fontSize: 11.5, height: 1.5),
            ),
          ],
        ],
      ),
    );
  }
}
