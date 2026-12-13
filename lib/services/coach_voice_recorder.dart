import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Records one sentence for the coach.
///
/// The screen owns the flow (status, permission, cancel) and this seam owns the
/// microphone, so the tests never touch a device.
abstract class CoachVoiceRecorder {
  Future<bool> hasPermission();

  /// Starts recording and returns the file it writes to.
  Future<String> start();

  /// Stops and returns the file, or null when nothing was recorded.
  Future<String?> stop();

  /// Throws away what was recorded.
  Future<void> cancel();
}

/// The device microphone.
class DeviceCoachVoiceRecorder implements CoachVoiceRecorder {
  DeviceCoachVoiceRecorder({AudioRecorder? recorder})
    : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;

  @override
  Future<bool> hasPermission() async {
    try {
      if (await _recorder.hasPermission()) return true;
      return await _recorder.hasPermission();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String> start() async {
    final Directory directory = await getTemporaryDirectory();
    final String path =
        '${directory.path}/coach_voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: path,
    );
    return path;
  }

  @override
  Future<String?> stop() async {
    try {
      return await _recorder.stop();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> cancel() async {
    try {
      await _recorder.cancel();
    } catch (_) {
      // Nothing to stop.
    }
  }
}
