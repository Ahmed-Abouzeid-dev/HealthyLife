/// Whether this device can give the app step counts at all.
enum StepsAvailability {
  /// The phone's health store is here and can answer.
  available,

  /// Health Connect is on the phone but too old to answer. It has to be
  /// updated before steps can be read.
  updateRequired,

  /// There is no health store here and there cannot be: an old Android, a work
  /// profile, a private space. The card is not shown at all.
  unsupported,
}

/// What the user has decided about the health permission.
enum StepsPermission { granted, denied, unknown }

/// The one door to the phone's step data.
///
/// The screens only ever talk to this interface, so widget tests and the design
/// previews run on a fake without a phone.
abstract class StepsService {
  /// Whether HealthKit or Health Connect exists on this device.
  Future<StepsAvailability> availability();

  /// The current answer without asking the user anything.
  Future<StepsPermission> checkPermission();

  /// Asks the system for read access to steps. The system only shows its own
  /// sheet the first time; afterwards this returns the stored answer.
  Future<StepsPermission> requestPermission();

  /// Steps walked since local midnight. Null when the system has no data yet.
  Future<int?> readTodaySteps();

  /// Opens this app's page in the system settings so a refused permission can
  /// be changed.
  Future<void> openSettings();
}
