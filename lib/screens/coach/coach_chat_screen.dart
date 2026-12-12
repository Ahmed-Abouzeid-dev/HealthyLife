import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../models/coach_chat.dart';
import '../../services/api/api_exception.dart';
import '../../services/coach_chat_repository.dart';
import '../../services/profile_data_store.dart';
import '../../services/repositories.dart';
import '../../widgets/app_page_header.dart';

/// The coach conversation.
///
/// The service answers one whole message at a time: there is no stream, so the
/// screen shows a clear sending state and waits. The screen has a route but no
/// button opens it yet: where the coach lives in the app is still open.
class CoachChatScreen extends StatefulWidget {
  const CoachChatScreen({super.key, this.repository});

  /// The chat the tests hand in; the app builds the server one.
  final CoachChatRepository? repository;

  /// The route, so a future entry point only has to push it.
  static Route<void> route({CoachChatRepository? repository}) =>
      MaterialPageRoute<void>(
        builder: (_) => CoachChatScreen(repository: repository),
      );

  @override
  State<CoachChatScreen> createState() => _CoachChatScreenState();
}

class _CoachChatScreenState extends State<CoachChatScreen> {
  late final CoachChatRepository _repository =
      widget.repository ?? createCoachChatRepository();

  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  final List<CoachMessage> _messages = <CoachMessage>[];
  List<String> _suggestions = const <String>[];
  CoachProfile? _profile;
  CoachToday? _today;

  bool _loading = true;
  bool _sending = false;
  bool _blocked = false;
  String _error = '';
  String _failedMessage = '';

  bool get _isArabic =>
      Localizations.localeOf(context).languageCode.toLowerCase() == 'ar';

  String get _lang => _isArabic ? 'ar' : 'en';

  bool get _canSend =>
      !_sending && !_blocked && _input.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _input.addListener(() => setState(() {}));
    unawaited(_open());
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// The greeting and the starting questions. A failure is not an error the
  /// person has to act on: the screen opens with a local greeting instead.
  Future<void> _open() async {
    String name = '';
    try {
      final ProfileData profile = await ProfileDataStore.load();
      final String full = profile.fullName.trim();
      if (full.isNotEmpty) name = full.split(RegExp(r'\s+')).first;
      _profile = _profileFrom(profile);
    } catch (_) {
      // A profile that cannot be read only means a greeting without a name.
    }
    try {
      _today = await _repository.today();
    } catch (_) {
      _today = null;
    }
    try {
      final CoachWelcome welcome = await _repository.welcome(
        name: name,
        lang: _lang,
      );
      if (!mounted) return;
      setState(() {
        _loading = false;
        _messages.add(
          CoachMessage(
            fromCoach: true,
            text: welcome.greeting.isEmpty
                ? tr(context, 'coachLocalGreeting')
                : welcome.greeting,
          ),
        );
        _suggestions = welcome.suggestions;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _messages.add(
          CoachMessage(fromCoach: true, text: tr(context, 'coachLocalGreeting')),
        );
        _suggestions = const <String>[];
      });
    }
  }

  CoachProfile _profileFrom(ProfileData profile) {
    int? age;
    final DateTime? born = DateTime.tryParse(profile.dateOfBirth.trim());
    if (born != null) {
      final DateTime now = DateTime.now();
      age = now.year - born.year;
      if (now.month < born.month ||
          (now.month == born.month && now.day < born.day)) {
        age -= 1;
      }
      if (age < 0 || age > 120) age = null;
    }
    final String? sex = profile.gender?.toLowerCase();
    return CoachProfile(
      weightKg: profile.currentWeightKg,
      heightCm: profile.heightCm,
      ageYears: age,
      sex: sex == 'male' || sex == 'female' ? sex : null,
    );
  }

  Future<void> _send([String? preset]) async {
    final String text = (preset ?? _input.text).trim();
    if (text.isEmpty || _sending || _blocked) return;
    _input.clear();
    setState(() {
      _messages.add(CoachMessage(fromCoach: false, text: text));
      _suggestions = const <String>[];
      _sending = true;
      _error = '';
      _failedMessage = text;
    });
    _scrollToEnd();
    try {
      final CoachReply reply = await _repository.ask(
        message: text,
        lang: _lang,
        profile: _profile,
        today: _today,
      );
      if (!mounted) return;
      setState(() {
        _sending = false;
        _messages.add(
          CoachMessage(
            fromCoach: true,
            text: reply.reply.isEmpty ? tr(context, 'coachEmptyReply') : reply.reply,
          ),
        );
        _blocked = reply.blocked;
      });
      _scrollToEnd();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = _messageFor(error);
      });
      _scrollToEnd();
    }
  }

  String _messageFor(Object error) {
    if (error is ApiException) {
      return switch (error.failure) {
        ApiFailure.unauthorized => tr(context, 'healthGuideSession'),
        ApiFailure.forbidden => tr(context, 'healthGuideForbidden'),
        ApiFailure.network => tr(context, 'healthGuideNetwork'),
        ApiFailure.timeout => tr(context, 'healthGuideTimeout'),
        _ => tr(context, 'coachFailed'),
      };
    }
    return tr(context, 'coachFailed');
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    return Scaffold(
      backgroundColor: appPalette.background,
      appBar: AppPageHeader(
        title: tr(context, 'coachTitle'),
        subtitle: tr(context, 'coachSubtitle'),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            Expanded(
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
                  : ListView(
                      controller: _scroll,
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        14,
                        10,
                        14,
                        12,
                      ),
                      children: <Widget>[
                        for (final CoachMessage message in _messages)
                          _bubble(message),
                        if (_sending) _typing(),
                        if (_error.isNotEmpty) _errorCard(),
                        if (_blocked) ...<Widget>[
                          const SizedBox(height: 10),
                          _note(tr(context, 'coachBlocked')),
                        ],
                        if (!_sending &&
                            !_blocked &&
                            _error.isEmpty &&
                            _suggestions.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              for (final String suggestion in _suggestions)
                                _suggestion(suggestion),
                            ],
                          ),
                        ],
                      ],
                    ),
            ),
            _composer(),
          ],
        ),
      ),
    );
  }

  Widget _bubble(CoachMessage message) {
    final bool mine = !message.fromCoach;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 8),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: <Widget>[
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              decoration: BoxDecoration(
                color: mine ? appPalette.primary : appPalette.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: mine ? appPalette.primary : appPalette.border,
                ),
              ),
              child: Text(
                message.text,
                style: TextStyle(
                  color: mine ? appPalette.onPrimary : appPalette.text,
                  fontSize: 14,
                  height: 1.55,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _typing() {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 8),
      child: Row(
        children: <Widget>[
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 10),
          Text(
            tr(context, 'coachThinking'),
            style: TextStyle(color: appPalette.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _errorCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: appPalette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appPalette.border),
      ),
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
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => _send(_failedMessage),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(tr(context, 'healthGuideRetry')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _note(String text) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: appPalette.tintBlue,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.lock_outline_rounded, size: 16, color: appPalette.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: appPalette.text,
                fontSize: 12.5,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _suggestion(String text) {
    return GestureDetector(
      onTap: () => _send(text),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: appPalette.surface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: appPalette.border),
        ),
        child: Text(
          text,
          style: TextStyle(color: appPalette.text, fontSize: 13),
        ),
      ),
    );
  }

  Widget _composer() {
    final bool enabled = !_blocked && !_sending;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 14, 12),
      decoration: BoxDecoration(
        color: appPalette.surface,
        border: Border(top: BorderSide(color: appPalette.border)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: TextField(
              controller: _input,
              enabled: enabled,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              style: TextStyle(color: appPalette.text, fontSize: 14),
              decoration: InputDecoration(
                isCollapsed: true,
                hintText: _blocked
                    ? tr(context, 'coachBlockedHint')
                    : tr(context, 'coachHint'),
                hintStyle: TextStyle(color: appPalette.muted, fontSize: 13.5),
                filled: true,
                fillColor: appPalette.fieldFill,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: appPalette.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: appPalette.border),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 46,
            height: 46,
            child: ElevatedButton(
              onPressed: _canSend ? () => _send() : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: appPalette.primary,
                disabledBackgroundColor: appPalette.border,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: EdgeInsets.zero,
              ),
              child: Icon(
                _sending ? Icons.hourglass_bottom_rounded : Icons.send_rounded,
                size: 20,
                color: appPalette.onPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
