/// One option the medicine guide offers for a need.
class MedicineOption {
  const MedicineOption({
    this.genericAr = '',
    this.genericEn = '',
    this.brands = const <String>[],
    this.formAr = '',
    this.formEn = '',
    this.usesAr = '',
    this.usesEn = '',
    this.cautionsAr = '',
    this.cautionsEn = '',
    this.otc = true,
    this.selfCare = false,
  });

  final String genericAr;
  final String genericEn;
  final List<String> brands;
  final String formAr;
  final String formEn;
  final String usesAr;
  final String usesEn;
  final String cautionsAr;
  final String cautionsEn;
  final bool otc;
  final bool selfCare;

  factory MedicineOption.fromJson(Map<String, dynamic> json) {
    String text(Object? value) => '${value ?? ''}'.trim();
    return MedicineOption(
      genericAr: text(json['generic_ar']),
      genericEn: text(json['generic_en']),
      brands: json['brands'] is List
          ? (json['brands'] as List<Object?>)
                .map((Object? item) => text(item))
                .where((String item) => item.isNotEmpty)
                .toList(growable: false)
          : const <String>[],
      formAr: text(json['form_ar']),
      formEn: text(json['form_en']),
      usesAr: text(json['uses_ar']),
      usesEn: text(json['uses_en']),
      cautionsAr: text(json['cautions_ar']),
      cautionsEn: text(json['cautions_en']),
      otc: json['otc'] as bool? ?? true,
      selfCare: json['self_care'] as bool? ?? false,
    );
  }
}

/// A need (a symptom or a topic) and the options the guide lists for it.
class MedicineNeed {
  const MedicineNeed({
    required this.id,
    this.titleAr = '',
    this.titleEn = '',
    this.options = const <MedicineOption>[],
    this.doctorIfAr = const <String>[],
    this.doctorIfEn = const <String>[],
    this.noteAr = '',
    this.noteEn = '',
    this.category = '',
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final List<MedicineOption> options;
  final List<String> doctorIfAr;
  final List<String> doctorIfEn;
  final String noteAr;
  final String noteEn;
  final String category;

  factory MedicineNeed.fromJson(Map<String, dynamic> json) {
    String text(Object? value) => '${value ?? ''}'.trim();
    List<String> texts(Object? value) => value is List
        ? (value as List<Object?>)
              .map((Object? item) => text(item))
              .where((String item) => item.isNotEmpty)
              .toList(growable: false)
        : const <String>[];
    return MedicineNeed(
      id: text(json['id']),
      titleAr: text(json['title_ar']),
      titleEn: text(json['title_en']),
      options: json['options'] is List
          ? (json['options'] as List<Object?>)
                .whereType<Map<Object?, Object?>>()
                .map(
                  (Map<Object?, Object?> item) => MedicineOption.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList(growable: false)
          : const <MedicineOption>[],
      doctorIfAr: texts(json['doctor_if_ar']),
      doctorIfEn: texts(json['doctor_if_en']),
      noteAr: text(json['note_ar']),
      noteEn: text(json['note_en']),
      category: text(json['category']),
    );
  }
}

/// A topic the guide covers, as the chips list it.
class MedicineTopic {
  const MedicineTopic({
    required this.id,
    this.titleAr = '',
    this.titleEn = '',
    this.category = '',
  });

  final String id;
  final String titleAr;
  final String titleEn;
  final String category;

  factory MedicineTopic.fromJson(Map<String, dynamic> json) {
    String text(Object? value) => '${value ?? ''}'.trim();
    return MedicineTopic(
      id: text(json['id']),
      titleAr: text(json['title_ar']),
      titleEn: text(json['title_en']),
      category: text(json['category']),
    );
  }
}

/// What the guide answered: options, a referral, or nothing matched.
class MedicineGuideResult {
  const MedicineGuideResult({
    required this.status,
    this.match = '',
    this.needs = const <MedicineNeed>[],
    this.suggestions = const <MedicineTopic>[],
    this.referralAr = '',
    this.referralEn = '',
    this.doctorAdviceAr = '',
    this.doctorAdviceEn = '',
    this.messageAr = '',
    this.messageEn = '',
    this.matchNoteAr = '',
    this.matchNoteEn = '',
    this.safetyAr = '',
    this.safetyEn = '',
    this.pharmacistNoteAr = '',
    this.pharmacistNoteEn = '',
    this.disclaimerAr = '',
    this.disclaimerEn = '',
  });

  final String status;
  final String match;
  final List<MedicineNeed> needs;
  final List<MedicineTopic> suggestions;
  final String referralAr;
  final String referralEn;
  final String doctorAdviceAr;
  final String doctorAdviceEn;
  final String messageAr;
  final String messageEn;
  final String matchNoteAr;
  final String matchNoteEn;
  final String safetyAr;
  final String safetyEn;
  final String pharmacistNoteAr;
  final String pharmacistNoteEn;
  final String disclaimerAr;
  final String disclaimerEn;

  bool get isReferral => status == 'referral';
  bool get hasOptions => needs.isNotEmpty;

  factory MedicineGuideResult.fromJson(Map<String, dynamic> json) {
    String text(Object? value) => '${value ?? ''}'.trim();
    return MedicineGuideResult(
      status: text(json['status']).isEmpty ? 'no_match' : text(json['status']),
      match: text(json['match']),
      needs: json['needs'] is List
          ? (json['needs'] as List<Object?>)
                .whereType<Map<Object?, Object?>>()
                .map(
                  (Map<Object?, Object?> item) => MedicineNeed.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList(growable: false)
          : const <MedicineNeed>[],
      suggestions: json['suggestions'] is List
          ? (json['suggestions'] as List<Object?>)
                .whereType<Map<Object?, Object?>>()
                .map(
                  (Map<Object?, Object?> item) => MedicineTopic.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList(growable: false)
          : const <MedicineTopic>[],
      referralAr: text(json['referral_ar']),
      referralEn: text(json['referral_en']),
      doctorAdviceAr: text(json['doctor_advice_ar']),
      doctorAdviceEn: text(json['doctor_advice_en']),
      messageAr: text(json['message_ar']),
      messageEn: text(json['message_en']),
      matchNoteAr: text(json['match_note_ar']),
      matchNoteEn: text(json['match_note_en']),
      safetyAr: text(json['safety_ar']),
      safetyEn: text(json['safety_en']),
      pharmacistNoteAr: text(json['pharmacist_note_ar']),
      pharmacistNoteEn: text(json['pharmacist_note_en']),
      disclaimerAr: text(json['disclaimer_ar']),
      disclaimerEn: text(json['disclaimer_en']),
    );
  }
}
