import 'package:flutter/material.dart';

import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../widgets/app_page_header.dart';
import 'privacy_policy_content.dart';

/// The privacy policy: what the app does with data, in the person's language.
///
/// Reached from Settings > Privacy Policy, and on Android from Health Connect's
/// permission screen, which opens it through [routeName].
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  /// The route the Android side opens when Health Connect asks for the
  /// explanation behind the steps permission.
  static const String routeName = '/privacy';

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final bool isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final List<PrivacySection> sections = isArabic
        ? privacySectionsArabic
        : privacySectionsEnglish;
    final TextStyle body = TextStyle(
      color: appPalette.muted,
      fontSize: 13,
      height: 1.65,
    );

    return Scaffold(
      backgroundColor: appPalette.background,
      appBar: AppPageHeader(title: tr(context, 'privacyPolicy')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 30),
          children: <Widget>[
            Text(
              isArabic ? privacyUpdatedArabic : privacyUpdatedEnglish,
              style: TextStyle(color: appPalette.muted, fontSize: 12),
            ),
            const SizedBox(height: 10),
            Text(
              isArabic ? privacyIntroArabic : privacyIntroEnglish,
              style: body.copyWith(color: appPalette.text),
            ),
            for (final PrivacySection section in sections) ...<Widget>[
              const SizedBox(height: 22),
              Text(
                section.title,
                style: TextStyle(
                  color: appPalette.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              for (final PrivacyBlock block in section.blocks)
                Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 8),
                  child: block.kind == PrivacyBlockKind.bullet
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                top: 8,
                                end: 8,
                                start: 2,
                              ),
                              child: Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: appPalette.accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text.rich(
                                TextSpan(children: _spans(block.text)),
                                style: body,
                              ),
                            ),
                          ],
                        )
                      : Text.rich(
                          TextSpan(children: _spans(block.text)),
                          style: body,
                        ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  /// The policy marks the important lead of a bullet with `**`, the way the
  /// Markdown file does, so those runs are drawn bold.
  List<TextSpan> _spans(String text) {
    final List<String> parts = text.split('**');
    return <TextSpan>[
      for (int index = 0; index < parts.length; index++)
        if (parts[index].isNotEmpty)
          TextSpan(
            text: parts[index],
            style: TextStyle(
              fontWeight: index.isOdd ? FontWeight.w800 : FontWeight.w400,
              color: index.isOdd ? appPalette.text : appPalette.muted,
            ),
          ),
    ];
  }
}
