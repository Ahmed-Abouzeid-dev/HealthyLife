/// The drinking-water target the service works out from the body, activity and
/// climate. It is a target, not a medical requirement.
class WaterPrediction {
  const WaterPrediction({
    this.status = '',
    this.drinkingWaterL = 0,
    this.totalWaterL = 0,
    this.rangeLowL = 0,
    this.rangeHighL = 0,
    this.meaning = '',
    this.cautions = const <String>[],
    this.assumptions = const <String>[],
  });

  final String status;

  /// Litres of drinking water a day.
  final double drinkingWaterL;

  /// All water, food included.
  final double totalWaterL;
  final double rangeLowL;
  final double rangeHighL;
  final String meaning;

  /// What the service says to watch out for. The first one is shown when the
  /// answer is not a plain "ok".
  final List<String> cautions;
  final List<String> assumptions;

  bool get ok => status.isEmpty || status == 'ok';

  factory WaterPrediction.fromJson(Map<String, dynamic> json) {
    String text(Object? value) => '${value ?? ''}'.trim();
    double number(Object? value) =>
        value is num ? value.toDouble() : double.tryParse(text(value)) ?? 0;
    List<String> texts(Object? value) => value is List
        ? (value as List<Object?>)
              .map((Object? item) => text(item))
              .where((String item) => item.isNotEmpty)
              .toList(growable: false)
        : const <String>[];

    final Object? range = json['range_liters_day'];
    final List<Object?> rangeList = range is List ? range : const <Object?>[];
    return WaterPrediction(
      status: text(json['status']),
      drinkingWaterL: number(json['predicted_plain_water_intake_liters_day']),
      totalWaterL: number(json['total_water_target_liters_day']),
      rangeLowL: rangeList.isNotEmpty ? number(rangeList.first) : 0,
      rangeHighL: rangeList.length > 1 ? number(rangeList[1]) : 0,
      meaning: text(json['target_meaning']),
      cautions: texts(json['cautions']),
      assumptions: texts(json['assumptions']),
    );
  }
}
