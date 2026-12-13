/// The API paths, spelled exactly as the Swagger document lists them
/// (OpenAPI 3.0.1, HealthyPlatform.WebAPI, 36 operations).
///
/// A resource that is not listed here has no endpoint yet. The local store
/// keeps serving those features, and the gap is reported rather than guessed
/// at.
abstract final class ApiRoutes {
  // Auth
  static const String register = '/api/Auth/register';
  static const String verifyRegistrationOtp =
      '/api/Auth/verify-registration-otp';
  static const String resendRegistrationOtp =
      '/api/Auth/resend-registration-otp';
  static const String login = '/api/Auth/login';
  static const String googleLogin = '/api/Auth/google-login';
  static const String forgotPassword = '/api/Auth/forgot-password';
  static const String verifyOtp = '/api/Auth/verify-otp';
  static const String resetPassword = '/api/Auth/reset-password';
  static const String refresh = '/api/Auth/refresh';
  static const String logout = '/api/Auth/logout';
  static const String changePassword = '/api/Auth/change-password';
  static const String account = '/api/Auth/account';

  // Cardio is written per session only: POST /api/Cardio creates one,
  // PUT/DELETE /api/Cardio/{id} replace and remove one. The day total below is
  // read-only for us; nothing writes it, so a session is never counted twice.
  static const String cardio = '/api/Cardio';
  static const String cardioToday = '/api/Cardio/today';
  static const String cardioWeekly = '/api/Cardio/weekly';
  static const String cardioHistory = '/api/Cardio/history';
  static String cardioSession(int id) => '/api/Cardio/$id';

  // Health: blood pressure, blood sugar, medical history and medications.
  // The API has no delete for a reading, so a reading the app records stays on
  // the server too; medications and their doses can be removed by id.
  static const String bloodPressure = '/api/blood-pressure';
  static String bloodPressureEntry(int id) => '/api/blood-pressure/$id';
  static const String bloodPressureLatest = '/api/blood-pressure/latest';
  static const String bloodSugar = '/api/blood-sugar';
  static String bloodSugarEntry(int id) => '/api/blood-sugar/$id';
  static const String bloodSugarLatest = '/api/blood-sugar/latest';
  static const String medicalHistory = '/api/medical-history';
  static const String medicalToday = '/api/medical/today';
  static const String medications = '/api/medications';
  static String medication(int id) => '/api/medications/$id';
  static String medicationDoses(int id) => '/api/medications/$id/doses';
  static String medicationDose(int id, int doseId) =>
      '/api/medications/$id/doses/$doseId';

  // Lab reading (the AI service, proxied under /api/ai).
  static const String labsRead = '/api/ai/v1/labs/read';
  static const String labsReadText = '/api/ai/v1/labs/read-text';
  // The AI service, proxied under /api/ai.
  static const String vitalsAnalyze = '/api/ai/v1/vitals/analyze';
  static const String medicineGuide = '/api/ai/v1/medicines/guide';
  static const String medicineNeeds = '/api/ai/v1/medicines/needs';
  static const String dailyPlan = '/api/ai/v1/daily-plan';
  static const String barcodeLookup = '/api/ai/v1/barcode/lookup';
  static const String chat = '/api/ai/v1/chat';
  static const String chatWelcome = '/api/ai/v1/chat/welcome';
  static const String voiceStatus = '/api/ai/v1/voice/status';
  static const String voiceLog = '/api/ai/v1/log/voice';
  static const String aiWaterLog = '/api/ai/v1/water/log';
  static const String aiMealLog = '/api/ai/v1/log/meal';
  static const String foodRecognize = '/api/ai/v1/food/recognize';
  static const String foodPortion = '/api/ai/v1/food/portion';

  // Water
  static const String waterToday = '/api/Water/today';
  // The AI service's drinking-water target, proxied under /api/ai.
  static const String waterPredict = '/api/ai/water/predict';
  static const String water = '/api/Water';
  static const String waterWeekly = '/api/Water/weekly';
  static String waterEntry(int id) => '/api/Water/$id';

  // Sleep
  static const String sleep = '/api/Sleep';
  static const String sleepLatest = '/api/Sleep/latest';
  static const String sleepSummary = '/api/Sleep/summary';
  static const String sleepWeekly = '/api/Sleep/weekly';
  static String sleepEntry(int id) => '/api/Sleep/$id';

  // Profile and weight
  static const String profile = '/api/Profile';
  static const String weight = '/api/weight';
  static String weightEntry(int id) => '/api/weight/$id';

  // Nutrition and the rest of the platform
  static const String dashboard = '/api/Dashboard';
  static const String foodSearch = '/api/FoodSearch/foods';

  /// The logged food entries: name, grams, calories, meal and date.
  static const String foodLog = '/api/food-log';
  static const String nutritionMealPlan = '/api/nutrition/meal-plan';
  static const String nutritionMealPlanGenerate =
      '/api/nutrition/meal-plan/generate';
  static const String nutritionTodaySummary = '/api/nutrition/today-summary';
  static const String nutritionWeekly = '/api/nutrition/weekly';
  static String nutritionMealPlanItem(int id) =>
      '/api/nutrition/meal-plan/items/$id/eaten';
  static const String notifications = '/api/Notifications';
  static const String notificationsUnreadCount =
      '/api/Notifications/unread-count';
  static String notificationRead(int id) => '/api/Notifications/$id/read';
  static const String weatherForecast = '/WeatherForecast';
}
