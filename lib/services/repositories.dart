import 'api/server_blood_pressure_repository.dart';
import 'api/server_blood_sugar_repository.dart';
import 'api/server_cardio_repository.dart';
import 'api/api_barcode_lookup_repository.dart';
import 'api/api_coach_chat_repository.dart';
import 'api/api_ai_log_sync.dart';
import 'api/api_daily_plan_repository.dart';
import 'api/api_food_recognition_repository.dart';

import 'api/api_coach_voice_repository.dart';
import 'api/api_medicine_guide_repository.dart';
import 'api/api_vitals_analyzer.dart';
import 'api/api_water_prediction_repository.dart';
import 'api/server_medical_history_repository.dart';
import 'api/server_medication_repository.dart';
import 'api/api_lab_reading_repository.dart';
import 'api/server_nutrition_repository.dart';
import 'api/server_sleep_repository.dart';
import 'api/server_weight_repository.dart';
import 'api/server_water_repository.dart';
import 'barcode_lookup_repository.dart';
import 'blood_pressure_repository.dart';
import 'daily_plan_repository.dart';
import 'blood_sugar_repository.dart';
import 'cardio_session_repository.dart';
import 'coach_chat_repository.dart';
import 'ai_log_sync.dart';
import 'coach_voice_repository.dart';
import 'food_recognition_repository.dart';
import 'vitals_analyzer.dart';
import 'medical_history_repository.dart';
import 'medicine_guide_repository.dart';
import 'lab_reading_repository.dart';
import 'medication_repository.dart';
import 'local_blood_pressure_repository.dart';
import 'local_blood_sugar_repository.dart';
import 'local_cardio_session_repository.dart';
import 'local_medical_history_repository.dart';
import 'local_medication_repository.dart';
import 'local_sleep_repository.dart';
import 'local_weight_repository.dart';
import 'local_water_repository.dart';
import 'nutrition_repository.dart';
import 'sleep_repository.dart';
import 'water_prediction_repository.dart';
import 'water_repository.dart';
import 'weight_repository.dart';

/// The repository each screen builds when none is passed in.
///
/// One place decides which implementation runs, so the screens keep their
/// constructor default and no screen has to know whether the backend is
/// wired. A screen that wants the local store only (a test, for example) still
/// passes its own instance.
WaterRepository createWaterRepository() =>
    ServerWaterRepository(local: LocalWaterRepository());

SleepRepository createSleepRepository() =>
    ServerSleepRepository(local: LocalSleepRepository());

CardioSessionRepository createCardioRepository() =>
    ServerCardioRepository(local: LocalCardioSessionRepository());

WeightRepository createWeightRepository() =>
    ServerWeightRepository(local: LocalWeightRepository());

/// Nutrition: the device for everything, the backend catalogue for the food
/// search.
NutritionRepository createNutritionRepository() =>
    ServerNutritionRepository();

/// Health: readings, history and medications, each saved on the device first
/// and mirrored to the backend.
BloodPressureRepository createBloodPressureRepository() =>
    ServerBloodPressureRepository(local: LocalBloodPressureRepository());

BloodSugarRepository createBloodSugarRepository() =>
    ServerBloodSugarRepository(local: LocalBloodSugarRepository());

MedicalHistoryRepository createMedicalHistoryRepository() =>
    ServerMedicalHistoryRepository(local: LocalMedicalHistoryRepository());

MedicationRepository createMedicationRepository() =>
    ServerMedicationRepository(local: LocalMedicationRepository());

/// Lab reading: the AI service parses the numbers, the screen only shows them.
LabReadingRepository createLabReadingRepository() =>
    ApiLabReadingRepository();
/// Vitals: the analyzer reads a measurement and says what it means.
VitalsAnalyzer createVitalsAnalyzer() => ApiVitalsAnalyzer();

/// Drug guide: the AI service picks the options, the screen only shows them.
MedicineGuideRepository createMedicineGuideRepository() =>
    ApiMedicineGuideRepository();

/// Barcode: the AI service looks the product up, the screen only shows it.
BarcodeLookupRepository createBarcodeLookupRepository() =>
    ApiBarcodeLookupRepository();
/// Coach chat: the AI service answers, the screen only shows the reply.
CoachChatRepository createCoachChatRepository() => ApiCoachChatRepository();

/// Daily plan: the AI service works out the gap, the screen only shows it.
DailyPlanRepository createDailyPlanRepository() => ApiDailyPlanRepository();

/// Coach voice: the AI service transcribes, the screen only shows it.
CoachVoiceRepository createCoachVoiceRepository() => ApiCoachVoiceRepository();
/// Food photos: the AI service names the dish and the portion.
FoodRecognitionRepository createFoodRecognitionRepository() =>
    ApiFoodRecognitionRepository();

/// Sends the app's own saves to the AI service, quietly.
AiLogSync createAiLogSync() => ApiAiLogSync();

/// Water: the AI service works out the daily target, the screen only shows it.
WaterPredictionRepository createWaterPredictionRepository() =>
    ApiWaterPredictionRepository();
