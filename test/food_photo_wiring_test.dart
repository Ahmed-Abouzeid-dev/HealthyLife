import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/screens/nutrition/nutrition_home_screen.dart';
import 'package:healthylife/services/api/api_food_recognition_repository.dart';
import 'package:healthylife/services/food_recognition_repository.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SecureStore.instance = InMemorySecureStore();
  });

  test('a meal photo is read by the service, not left for later', () {
    // The screen used to fall back to the repository that recognises nothing,
    // so the camera flow could never fill a meal in. It must be the real one.
    final NutritionHomeScreen screen = NutritionHomeScreen();

    expect(screen.foodRecognition, isA<ApiFoodRecognitionRepository>());
    expect(screen.foodRecognition, isNot(isA<PendingFoodRecognitionRepository>()));
  });
}
