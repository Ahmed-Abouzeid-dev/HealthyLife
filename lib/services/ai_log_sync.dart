import 'dart:async';

/// Tells the AI service about a log the app has already saved.
///
/// The app's own save is the record; this only keeps the service's picture of
/// the day in step, so it is additive: a failure here is swallowed and the
/// person is never shown an error for it.
abstract class AiLogSync {
  /// A water entry that was just saved, in millilitres.
  Future<void> water(double ml);

  /// A meal that was just saved, when it came from the dish catalog. A meal
  /// the app logged on its own has no `dishId`, and the service needs one, so
  /// nothing is sent for it.
  Future<void> meal({required String dishId, required double grams});
}

/// The default: nothing is sent, for screens built without a service.
class SilentAiLogSync implements AiLogSync {
  const SilentAiLogSync();

  @override
  Future<void> water(double ml) async {}

  @override
  Future<void> meal({required String dishId, required double grams}) async {}
}

/// Runs a sync and drops whatever it throws, so a service that is down never
/// reaches the person or the save.
void syncQuietly(Future<void> Function() work) {
  unawaited(() async {
    try {
      await work();
    } catch (_) {
      // The local save is the record; the service catching up can wait.
    }
  }());
}
