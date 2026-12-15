import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../models/coach_chat.dart';
import '../../services/api/api_exception.dart';
import '../../models/voice_reading.dart';
import '../../services/coach_chat_repository.dart';
import '../../services/coach_voice_recorder.dart';
import '../../services/coach_voice_repository.dart';
import '../../services/profile_data_store.dart';
import '../../services/repositories.dart';
import '../../widgets/app_page_header.dart';

/// The coach conversation.
///
/// The service answers one whole message at a time: there is no stream, so the
/// screen shows a clear sending state and waits. The screen has a route but no
/// button opens it yet: where the coach lives in the app is still open.
class CoachChatScreen extends StatefulWidget {
  const CoachChatScreen({
    super.key,
    this.repository,
    this.voiceRepository,
    this.recorder,
  });

  /// The chat the tests hand in; the app builds the server one.
  final CoachChatRepository? repository;

  /// The voice route, and the microphone behind it.
  final CoachVoiceRepository? voiceRepository;
  final CoachVoiceRecorder? recorder;

  /// What one message may carry. The service refuses anything longer, and a
  /// longer turn in the history would make every later message fail too.
  static const int messageLimit = 2000;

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
  late final CoachVoiceRepository _voice =
      widget.voiceRepository ?? createCoachVoiceRepository();
  late final CoachVoiceRecorder _recorder =
      widget.recorder ?? DeviceCoachVoiceRecorder();

  /// The voice entry: whether the service can transcribe, whether a recording
  /// is running, and what it heard before anything is saved.
  bool? _voiceAvailable;
  bool _voiceChecking = false;
  bool _recording = false;
  bool _reading = false;
  String _recordedPath = '';
  String _voiceError = '';
  VoiceReading? _heard;

  /// The daily water target the service worked out while answering, when the
  /// reply carried one. Nothing is shown when it does not.
  double? _waterTarget;

  /// The low and high end of the water target, when the service sends one.
  List<double>? _waterTargetRange;


  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  final List<CoachMessage> _messages = <CoachMessage>[];
  List<String> _suggestions = const <String>[];
  CoachProfile? _profile;

  bool _loading = true;
  bool _sending = false;
  bool _blocked = false;
  String _error = '';
  String _failedMessage = '';

  bool get _isArabic =>
      Localizations.localeOf(context).languageCode.toLowerCase() == 'ar';

  String get _lang => _isArabic ? 'ar' : 'en';

  bool get _canSend =>
      !_sending &&
      !_blocked &&
      _input.text.trim().isNotEmpty &&
      _input.text.trim().length <= CoachChatScreen.messageLimit;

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
    // Taken before the new message is added: history is what came before it.
    final List<CoachHistoryTurn> history = _history();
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
        history: history,
      );
      if (!mounted) return;
      setState(() {
        _sending = false;
        _messages.add(
          CoachMessage(
            fromCoach: true,
            text: reply.reply.isEmpty ? tr(context, 'coachEmptyReply') : reply.reply,
            note: reply.note,
          ),
        );
        _blocked = reply.blocked;
        if (reply.waterTargetLiters != null) {
          _waterTarget = reply.waterTargetLiters;
          _waterTargetRange = reply.waterTargetRangeL;
        }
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

  /// The last 20 turns of the conversation, so a follow-up has the turn it
  /// answers next to it.
  List<CoachHistoryTurn> _history() {
    final List<CoachMessage> tail = _messages.length > 20
        ? _messages.sublist(_messages.length - 20)
        : _messages;
    return tail
        // A turn longer than the service accepts would fail the whole request,
        // so it stays on this device instead of breaking every later message.
        .where(
          (CoachMessage message) =>
              message.text.length <= CoachChatScreen.messageLimit,
        )
        .map(
          (CoachMessage message) =>
              CoachHistoryTurn(fromCoach: message.fromCoach, text: message.text),
        )
        .toList(growable: false);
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

  /// Asks the service whether it can transcribe. The first call can take a
  /// long time while the service warms up, so the button shows a spinner and
  /// the rest of the screen stays usable.
  Future<void> _checkVoice() async {
    if (_voiceChecking || _recording) return;
    setState(() {
      _voiceChecking = true;
      _voiceError = '';
    });
    try {
      final VoiceStatus status = await _voice.status();
      if (!mounted) return;
      setState(() {
        _voiceChecking = false;
        _voiceAvailable = status.available;
        _voiceError = status.available ? '' : tr(context, 'coachVoiceOff');
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _voiceChecking = false;
        _voiceAvailable = false;
        _voiceError = error is ApiException
            ? _messageFor(error)
            : tr(context, 'coachVoiceOff');
      });
    }
  }

  Future<void> _startRecording() async {
    if (_recording || _reading || _sending) return;
    if (_voiceAvailable == null) {
      await _checkVoice();
      if (!mounted || _voiceAvailable != true) return;
    }
    if (_voiceAvailable != true) return;
    setState(() => _voiceError = '');
    try {
      if (!await _recorder.hasPermission()) {
        if (!mounted) return;
        setState(() => _voiceError = tr(context, 'coachVoiceNoPermission'));
        return;
      }
      final String path = await _recorder.start();
      if (!mounted) return;
      setState(() {
        _recording = true;
        _recordedPath = path;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _voiceError = tr(context, 'coachVoiceFailed'));
    }
  }

  Future<void> _stopRecording() async {
    if (!_recording) return;
    setState(() => _recording = false);
    String? path;
    try {
      path = await _recorder.stop();
    } catch (_) {
      path = null;
    }
    final String file = path ?? _recordedPath;
    if (!mounted) return;
    if (file.isEmpty) {
      setState(() => _voiceError = tr(context, 'coachVoiceFailed'));
      return;
    }
    await _readRecording(file);
  }

  Future<void> _cancelRecording() async {
    if (!_recording) return;
    setState(() => _recording = false);
    await _recorder.cancel();
    if (!mounted) return;
    setState(() => _recordedPath = '');
  }

  /// Sends the recording with `dry_run`: nothing is saved, the service only
  /// says what it heard.
  Future<void> _readRecording(String path) async {
    setState(() {
      _reading = true;
      _voiceError = '';
      _heard = null;
    });
    try {
      final DateTime now = DateTime.now();
      final String day =
          '${now.year.toString().padLeft(4, '0')}-'
          '${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}';
      final VoiceReading reading = await _voice.read(
        filePath: path,
        lang: _lang,
        day: day,
      );
      if (!mounted) return;
      setState(() {
        _reading = false;
        _heard = reading;
        if (!reading.understood) {
          _voiceError = tr(context, 'coachVoiceUnclear');
        }
      });
    } catch (error) {
      if (!mounted) return;
      // 404 means the backend does not carry the audio route yet: that is the
      // service being off, not a recording that failed, so the mic goes off
      // with the plain reason instead of asking for a retry that cannot work.
      final bool missingRoute =
          error is ApiException && error.statusCode == 404;
      final bool tooLarge =
          error is VoiceTooLargeException ||
          (error is ApiException && error.statusCode == 413);
      setState(() {
        _reading = false;
        if (tooLarge) {
          _voiceError = tr(context, 'coachVoiceTooLarge');
        } else if (missingRoute) {
          _voiceAvailable = false;
          _voiceError = tr(context, 'coachVoiceOff');
        } else {
          _voiceError = error is ApiException
              ? _messageFor(error)
              : tr(context, 'coachVoiceFailed');
        }
      });
    }
  }

  /// The person confirmed what was heard: it goes into the conversation as
  /// their own words, and the recording is dropped.
  Future<void> _confirmHeard() async {
    final VoiceReading? heard = _heard;
    if (heard == null) return;
    setState(() {
      _heard = null;
      _recordedPath = '';
    });
    final String words = heard.transcript.isNotEmpty
        ? heard.transcript
        : tr(context, 'coachVoiceConfirmed');
    await _send(words);
  }

  void _discardHeard() {
    setState(() {
      _heard = null;
      _recordedPath = '';
      _voiceError = '';
    });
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
                        if (_reading)
                          _voiceLine(
                            tr(context, 'coachVoiceReading'),
                            busy: true,
                          ),
                        if (_waterTarget != null)
                          _voiceLine(
                            _waterTargetRange == null
                                ? trArgs(
                                    context,
                                    'coachWaterTargetLine',
                                    <String>[
                                      _waterTarget!.toStringAsFixed(1),
                                    ],
                                  )
                                : trArgs(
                                    context,
                                    'coachWaterTargetRangeLine',
                                    <String>[
                                      _waterTarget!.toStringAsFixed(1),
                                      _waterTargetRange![0].toStringAsFixed(1),
                                      _waterTargetRange![1].toStringAsFixed(1),
                                    ],
                                  ),
                          ),
                        if (_voiceError.isNotEmpty)
                          _voiceLine(_voiceError, error: true),
                        if (_heard != null) _heardCard(_heard!),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    message.text,
                    style: TextStyle(
                      color: mine ? appPalette.onPrimary : appPalette.text,
                      fontSize: 14,
                      height: 1.55,
                    ),
                  ),
                  if (message.note != null && message.note!.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      message.note!,
                      style: TextStyle(
                        color: appPalette.muted,
                        fontSize: 11.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                ],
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

  /// A line about the voice entry: reading, an error, or why it is off.
  Widget _voiceLine(String text, {bool busy = false, bool error = false}) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (busy)
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            Icon(
              error ? Icons.info_outline_rounded : Icons.mic_none_rounded,
              size: 16,
              color: appPalette.muted,
            ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: appPalette.muted,
                fontSize: 12.5,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// What the service heard, before anything is saved.
  Widget _heardCard(VoiceReading heard) {
    final String numbers = <String>[
      if (heard.kcal != null)
        '${heard.kcal!.round()} ${tr(context, 'unitKcal')}',
      if (heard.proteinG != null)
        '${heard.proteinG!.round()} ${tr(context, 'proteinG')}',
      if (heard.waterMl != null)
        '${heard.waterMl!.round()} ${tr(context, 'ml')}',
    ].join(' · ');
    return Container(
      margin: const EdgeInsetsDirectional.only(bottom: 8),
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
            tr(context, 'coachVoiceHeard'),
            style: TextStyle(
              color: appPalette.text,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (heard.transcript.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              heard.transcript,
              style: TextStyle(
                color: appPalette.text,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
          // A sentence can name a whole meal: every food is listed, not only
          // the first one the service put at the top of its answer.
          if (heard.items.length > 1)
            for (final VoiceItem item in heard.items)
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 4),
                child: Text(
                  <String>[
                    item.name,
                    if (item.grams != null) '${item.grams!.round()} ${tr(context, 'dailyPlanGrams')}',
                    if (item.kcal != null) '${item.kcal!.round()} ${tr(context, 'unitKcal')}',
                  ].join(' · '),
                  style: TextStyle(color: appPalette.muted, fontSize: 12.5),
                ),
              )
          else if (heard.entryName.isNotEmpty || numbers.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              <String>[
                if (heard.entryName.isNotEmpty) heard.entryName,
                if (numbers.isNotEmpty) numbers,
              ].join(' · '),
              style: TextStyle(color: appPalette.muted, fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              TextButton.icon(
                onPressed: heard.understood ? _confirmHeard : null,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(tr(context, 'coachVoiceConfirm')),
              ),
              TextButton(
                onPressed: _discardHeard,
                child: Text(tr(context, 'coachVoiceDiscard')),
              ),
            ],
          ),
        ],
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
          if (!_blocked) ...<Widget>[
            if (_recording) ...<Widget>[
              IconButton(
                tooltip: tr(context, 'coachVoiceCancel'),
                onPressed: _cancelRecording,
                icon: Icon(Icons.close_rounded, color: appPalette.muted),
              ),
              IconButton(
                tooltip: tr(context, 'coachVoiceStop'),
                onPressed: _stopRecording,
                icon: Icon(Icons.stop_circle_rounded, color: appPalette.red),
              ),
            ] else
              IconButton(
                tooltip: _voiceAvailable == false
                    ? tr(context, 'coachVoiceOff')
                    : tr(context, 'coachVoiceStart'),
                onPressed: _voiceChecking || _reading || _sending
                    ? null
                    : _startRecording,
                icon: _voiceChecking
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        Icons.mic_rounded,
                        color: _voiceAvailable == false
                            ? appPalette.muted
                            : appPalette.accent,
                      ),
              ),
          ],
          Expanded(
            child: TextField(
              controller: _input,
              enabled: enabled,
              minLines: 1,
              maxLines: 4,
              maxLength: CoachChatScreen.messageLimit,
              buildCounter:
                  (
                    BuildContext context, {
                    required int currentLength,
                    required int? maxLength,
                    required bool isFocused,
                  }) {
                    // Nothing is shown until the message is nearly at the
                    // limit, so the box stays quiet for a normal message.
                    if (maxLength == null ||
                        maxLength - currentLength > 200) {
                      return null;
                    }
                    return Text(
                      '$currentLength / $maxLength',
                      style: TextStyle(color: appPalette.muted, fontSize: 11),
                    );
                  },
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
