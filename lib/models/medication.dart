/// One dose the user marked as taken.
class MedicationDose {
  const MedicationDose({
    required this.id,
    required this.date,
    required this.time,
    required this.takenAt,
  });

  final String id;

  /// The day the dose belongs to.
  final DateTime date;

  /// The reminder time it was taken for, "HH:mm".
  final String time;
  final DateTime takenAt;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'date': date.toIso8601String(),
    'time': time,
    'takenAt': takenAt.toIso8601String(),
  };

  factory MedicationDose.fromJson(Map<String, dynamic> json) {
    DateTime read(Object? value) {
      if (value is String && value.isNotEmpty) {
        return DateTime.tryParse(value) ?? DateTime.now();
      }
      return DateTime.now();
    }

    return MedicationDose(
      id: '${json['id'] ?? ''}',
      date: read(json['date']),
      time: '${json['time'] ?? ''}',
      takenAt: read(json['takenAt']),
    );
  }
}

/// One medication with its reminder times and the doses taken so far.
class Medication {
  const Medication({
    required this.id,
    required this.name,
    required this.dose,
    required this.times,
    this.note,
    this.remind = true,
    this.doses = const <MedicationDose>[],
  });

  final String id;
  final String name;
  final String dose;

  /// Local times in "HH:mm", the same format the water reminders use.
  final List<String> times;
  final String? note;
  final bool remind;
  final List<MedicationDose> doses;

  /// "حبة واحدة · 8:00 ص و8:00 م" — the line under the name in the list.
  String detailText(String Function(String time) clock) {
    final List<String> parts = <String>[dose];
    if (note != null && note!.trim().isNotEmpty) parts.add(note!.trim());
    if (times.isNotEmpty) {
      parts.add(times.map(clock).join(' و'));
    }
    return parts.join(' · ');
  }

  /// How many of today's reminder times were marked as taken.
  int takenToday(DateTime day) => doses
      .where(
        (MedicationDose dose) =>
            dose.date.year == day.year &&
            dose.date.month == day.month &&
            dose.date.day == day.day,
      )
      .map((MedicationDose dose) => dose.time)
      .toSet()
      .length;

  bool get hasDoseToday => takenToday(DateTime.now()) > 0;

  Medication copyWith({
    String? name,
    String? dose,
    List<String>? times,
    String? note,
    bool? remind,
    List<MedicationDose>? doses,
  }) => Medication(
    id: id,
    name: name ?? this.name,
    dose: dose ?? this.dose,
    times: times ?? this.times,
    note: note ?? this.note,
    remind: remind ?? this.remind,
    doses: doses ?? this.doses,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'dose': dose,
    'times': times,
    'note': note,
    'remind': remind,
    'doses': doses.map((MedicationDose dose) => dose.toJson()).toList(),
  };

  factory Medication.fromJson(Map<String, dynamic> json) {
    final Object? times = json['times'];
    final Object? doses = json['doses'];
    return Medication(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? ''}'.trim(),
      dose: '${json['dose'] ?? ''}'.trim(),
      times: times is List
          ? times
                .map((Object? time) => '${time ?? ''}'.trim())
                .where((String time) => time.isNotEmpty)
                .toList(growable: false)
          : const <String>[],
      note: json['note'] as String?,
      remind: json['remind'] as bool? ?? true,
      doses: doses is List
          ? doses
                .whereType<Map<Object?, Object?>>()
                .map(
                  (Map<Object?, Object?> item) => MedicationDose.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList(growable: false)
          : const <MedicationDose>[],
    );
  }
}
