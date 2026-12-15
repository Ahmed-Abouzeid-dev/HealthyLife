/// One food the service found in the sentence. A spoken sentence often names
/// a whole meal, and the service returns all of them.
class VoiceItem {
  const VoiceItem({
    this.dishId = '',
    this.name = '',
    this.grams,
    this.kcal,
    this.proteinG,
  });

  final String dishId;
  final String name;
  final double? grams;
  final double? kcal;
  final double? proteinG;

  factory VoiceItem.fromJson(Map<String, dynamic> json) {
    String text(Object? value) => '${value ?? ''}'.trim();
    double? number(Object? value) => value is num
        ? value.toDouble()
        : double.tryParse(text(value));
    final Map<String, dynamic> nutrition = json['nutrition'] is Map
        ? Map<String, dynamic>.from(json['nutrition'] as Map)
        : const <String, dynamic>{};
    return VoiceItem(
      dishId: text(json['dish_id']),
      name: text(json['dish_name']).isEmpty
          ? text(json['name'])
          : text(json['dish_name']),
      grams: number(json['grams']),
      kcal: number(nutrition['kcal']),
      proteinG: number(nutrition['protein_g']),
    );
  }
}

/// What the service heard and what it pulled out of it.
class VoiceReading {
  const VoiceReading({
    this.status = '',
    this.action = '',
    this.transcript = '',
    this.entryName = '',
    this.kcal,
    this.proteinG,
    this.carbsG,
    this.fatG,
    this.waterMl,
    this.messageAr = '',
    this.messageEn = '',
    this.needsConfirmation = false,
    this.needsClarification = false,
    this.items = const <VoiceItem>[],
  });

  final String status;

  /// meal, water or unknown, from the service's parse.
  final String action;

  /// The words the service heard.
  final String transcript;

  /// The entry it would write, when it understood one.
  final String entryName;
  final double? kcal;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;
  final double? waterMl;

  final String messageAr;
  final String messageEn;

  /// True when the service wants the person to confirm before it saves.
  final bool needsConfirmation;

  /// Every food the sentence named, in the order it was said.
  final List<VoiceItem> items;

  /// True when the service named something it can log. A sentence it could
  /// not place comes back as `unknown` or asking for a clarification.
  bool get understood =>
      !needsClarification &&
      action != 'unknown' &&
      (entryName.isNotEmpty || waterMl != null || kcal != null);

  /// True when the service says the sentence needs another answer before it
  /// can be logged.
  final bool needsClarification;

  String message({required bool arabic}) => arabic ? messageAr : messageEn;

  factory VoiceReading.fromJson(Map<String, dynamic> json) {
    String text(Object? value) => '${value ?? ''}'.trim();
    double? number(Object? value) => value is num
        ? value.toDouble()
        : double.tryParse(text(value));
    Map<String, dynamic> asMap(Object? value) => value is Map
        ? Map<String, dynamic>.from(value)
        : const <String, dynamic>{};

    // The service answers with `transcription` (the words), `parsed` (what it
    // pulled out of them) and `logged` (null on a dry run).
    final Map<String, dynamic> transcription = asMap(json['transcription']);
    final Map<String, dynamic> parsed = asMap(json['parsed']);
    final Map<String, dynamic> nutrition = asMap(parsed['nutrition']);
    final Map<String, dynamic> totals = asMap(parsed['totals']);

    return VoiceReading(
      status: text(json['status']),
      action: text(parsed['action']),
      transcript: text(transcription['text']).isEmpty
          ? text(json['transcript'])
          : text(transcription['text']),
      entryName: text(parsed['dish_name']).isEmpty
          ? text(parsed['dish_name_ar'])
          : text(parsed['dish_name']),
      kcal: number(nutrition['kcal']) ?? number(totals['kcal']),
      proteinG: number(nutrition['protein_g']) ?? number(totals['protein_g']),
      carbsG: number(nutrition['carbs_g']) ?? number(totals['carbs_g']),
      fatG: number(nutrition['fat_g']) ?? number(totals['fat_g']),
      waterMl: number(parsed['ml']),
      messageAr: text(parsed['message_ar']),
      messageEn: text(parsed['message_en']),
      // A dry run never writes, so the app always asks before sending.
      needsConfirmation: true,
      needsClarification: parsed['needs_clarification'] as bool? ?? false,
      items: parsed['items'] is List
          ? (parsed['items'] as List<Object?>)
                .whereType<Map<Object?, Object?>>()
                .map(
                  (Map<Object?, Object?> item) =>
                      VoiceItem.fromJson(Map<String, dynamic>.from(item)),
                )
                .where((VoiceItem item) => item.name.isNotEmpty)
                .toList(growable: false)
          : const <VoiceItem>[],
    );
  }
}
