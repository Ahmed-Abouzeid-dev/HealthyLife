import 'dart:io';

import 'package:app_settings/app_settings.dart';
import 'package:health/health.dart';

import 'steps_service.dart';
import '../app_feedback.dart';

/// Reads steps from Apple Health on iOS and Health Connect on Android.
class HealthStepsService implements StepsService {
  HealthStepsService({Health? health}) : _health = health ?? Health();

  final Health _health;
  bool _configured = false;

  static const List<HealthDataType> _types = <HealthDataType>[
    HealthDataType.STEPS,
  ];
  static const List<HealthDataAccess> _readOnly = <HealthDataAccess>[
    HealthDataAccess.READ,
  ];

  Future<void> _ensureConfigured() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  @override
  Future<StepsAvailability> availability() async {
    try {
      await _ensureConfigured();
      if (Platform.isAndroid) {
        // Health Connect answers three ways, and two of them need a different
        // sentence: update the app, or nothing can be read here at all.
        final HealthConnectSdkStatus? status =
            await _health.getHealthConnectSdkStatus();
        return switch (status) {
          HealthConnectSdkStatus.sdkAvailable => StepsAvailability.available,
          HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired =>
            StepsAvailability.updateRequired,
          _ => StepsAvailability.unsupported,
        };
      }
      if (!Platform.isIOS) {
        return StepsAvailability.unsupported;
      }
      return StepsAvailability.available;
    } catch (error) {
      AppLog.warn('lib/services/steps/steps_service_health.dart', error);
      return StepsAvailability.unsupported;
    }
  }

  @override
  Future<StepsPermission> checkPermission() async {
    try {
      await _ensureConfigured();
      final bool? granted = await _health.hasPermissions(
        _types,
        permissions: _readOnly,
      );
      if (granted == null) return StepsPermission.unknown;
      return granted ? StepsPermission.granted : StepsPermission.denied;
    } catch (error) {
      AppLog.warn('lib/services/steps/steps_service_health.dart', error);
      return StepsPermission.unknown;
    }
  }

  @override
  Future<StepsPermission> requestPermission() async {
    try {
      await _ensureConfigured();
      final bool granted = await _health.requestAuthorization(
        _types,
        permissions: _readOnly,
      );
      return granted ? StepsPermission.granted : StepsPermission.denied;
    } catch (error) {
      AppLog.warn('lib/services/steps/steps_service_health.dart', error);
      return StepsPermission.denied;
    }
  }

  @override
  Future<int?> readTodaySteps() async {
    try {
      await _ensureConfigured();
      final DateTime now = DateTime.now();
      final DateTime start = DateTime(now.year, now.month, now.day);
      final int total = await _health.getTotalStepsInInterval(start, now);
      return total <= 0 ? null : total;
    } catch (error) {
      AppLog.warn('lib/services/steps/steps_service_health.dart', error);
      return null;
    }
  }

  @override
  Future<void> openSettings() async {
    try {
      await _ensureConfigured();
      if (Platform.isAndroid) {
        final HealthConnectSdkStatus? status =
            await _health.getHealthConnectSdkStatus();
        if (status ==
            HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired) {
          // Out of date: the store page is where the update lives.
          await _health.installHealthConnect();
          return;
        }
        if (status == HealthConnectSdkStatus.sdkUnavailable) {
          // Nothing can be granted on this phone, so there is nowhere to go.
          return;
        }
      }
      // The permission lives in the system settings, so open this app's page.
      await AppSettings.openAppSettings();
    } catch (error) {
      AppLog.warn('lib/services/steps/steps_service_health.dart', error);
      // Opening settings is best effort: the button stays harmless if the
      // system refuses.
    }
  }
}

StepsService createStepsService() => HealthStepsService();
