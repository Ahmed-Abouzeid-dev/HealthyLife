/// The four groups the medical history screen and the API share.
enum MedicalHistoryGroup { allergies, conditions, surgeries, family }

extension MedicalHistoryGroupText on MedicalHistoryGroup {
  String get arabic => switch (this) {
    MedicalHistoryGroup.allergies => 'الحساسية',
    MedicalHistoryGroup.conditions => 'أمراض مزمنة',
    MedicalHistoryGroup.surgeries => 'عمليات سابقة',
    MedicalHistoryGroup.family => 'تاريخ عائلي',
  };

  /// The field name `PUT /api/medical-history` expects.
  String get wire => switch (this) {
    MedicalHistoryGroup.allergies => 'allergies',
    MedicalHistoryGroup.conditions => 'conditions',
    MedicalHistoryGroup.surgeries => 'surgeries',
    MedicalHistoryGroup.family => 'family',
  };
}

/// The whole medical history: four lists of short texts, exactly the shape
/// `GET`/`PUT /api/medical-history` uses, so a save replaces the history whole.
class MedicalHistory {
  const MedicalHistory({
    this.allergies = const <String>[],
    this.conditions = const <String>[],
    this.surgeries = const <String>[],
    this.family = const <String>[],
  });

  static const MedicalHistory empty = MedicalHistory();

  final List<String> allergies;
  final List<String> conditions;
  final List<String> surgeries;
  final List<String> family;

  List<String> of(MedicalHistoryGroup group) => switch (group) {
    MedicalHistoryGroup.allergies => allergies,
    MedicalHistoryGroup.conditions => conditions,
    MedicalHistoryGroup.surgeries => surgeries,
    MedicalHistoryGroup.family => family,
  };

  bool get isEmpty =>
      allergies.isEmpty &&
      conditions.isEmpty &&
      surgeries.isEmpty &&
      family.isEmpty;

  /// The same history with [text] added to [group]. A text already in the group
  /// is not added twice, and an empty one changes nothing.
  MedicalHistory withAdded(MedicalHistoryGroup group, String text) {
    final String value = text.trim();
    if (value.isEmpty) return this;
    if (of(group).contains(value)) return this;
    return _replace(group, <String>[...of(group), value]);
  }

  MedicalHistory withRemoved(MedicalHistoryGroup group, String text) {
    if (!of(group).contains(text)) return this;
    return _replace(
      group,
      of(group).where((String item) => item != text).toList(growable: false),
    );
  }

  MedicalHistory _replace(MedicalHistoryGroup group, List<String> items) =>
      switch (group) {
        MedicalHistoryGroup.allergies => MedicalHistory(
          allergies: items,
          conditions: conditions,
          surgeries: surgeries,
          family: family,
        ),
        MedicalHistoryGroup.conditions => MedicalHistory(
          allergies: allergies,
          conditions: items,
          surgeries: surgeries,
          family: family,
        ),
        MedicalHistoryGroup.surgeries => MedicalHistory(
          allergies: allergies,
          conditions: conditions,
          surgeries: items,
          family: family,
        ),
        MedicalHistoryGroup.family => MedicalHistory(
          allergies: allergies,
          conditions: conditions,
          surgeries: surgeries,
          family: items,
        ),
      };

  Map<String, Object?> toJson() => <String, Object?>{
    'allergies': allergies,
    'conditions': conditions,
    'surgeries': surgeries,
    'family': family,
  };

  factory MedicalHistory.fromJson(Map<String, dynamic> json) {
    List<String> read(Object? value) {
      if (value is! List) return <String>[];
      return value
          .whereType<Object?>()
          .map((Object? item) => '${item ?? ''}'.trim())
          .where((String item) => item.isNotEmpty)
          .toList(growable: false);
    }

    return MedicalHistory(
      allergies: read(json['allergies']),
      conditions: read(json['conditions']),
      surgeries: read(json['surgeries']),
      family: read(json['family']),
    );
  }
}
