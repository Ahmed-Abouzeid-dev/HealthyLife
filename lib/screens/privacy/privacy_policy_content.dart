/// The privacy policy the app shows, word for word as PRIVACY.md has it.
///
/// Generated from the file at the repository root, so the two cannot drift
/// apart. Keep them in step: change PRIVACY.md, then this file.
library;

/// One block of the policy: a sentence, or a bullet in a list.
enum PrivacyBlockKind { paragraph, bullet }

class PrivacyBlock {
  const PrivacyBlock(this.kind, this.text);

  final PrivacyBlockKind kind;
  final String text;
}

/// One heading of the policy and what sits under it.
class PrivacySection {
  const PrivacySection(this.title, this.blocks);

  final String title;
  final List<PrivacyBlock> blocks;
}

const String privacyUpdatedArabic = 'آخر تحديث: 15 ديسمبر 2026';
const String privacyUpdatedEnglish = 'Last updated: 15 December 2026';
const String privacyIntroArabic = 'هذا الملف يصف ما يفعله تطبيق HealthyLife بالبيانات فعليًا، كما هو مكتوب في الكود. لا يحتوي على وعود إضافية.';
const String privacyIntroEnglish = 'This file describes what the HealthyLife app actually does with data, as the code does it. It makes no promises beyond that.';

const List<PrivacySection> privacySectionsArabic = <PrivacySection>[
  PrivacySection(
    'ما الذي يجمعه التطبيق',
    <PrivacyBlock>[
      PrivacyBlock(PrivacyBlockKind.bullet, '**بيانات الحساب**: الاسم، البريد الإلكتروني، رقم الهاتف، تاريخ الميلاد، وكلمة السر. كلمة السر لا تُحفظ كما هي: يحفظ الخادم بصمة مشفّرة منها (hash)، وقد يحفظ الجهاز أثرًا مشفّرًا منها للتحقق عند غياب الاتصال.'),
      PrivacyBlock(PrivacyBlockKind.bullet, '**الملف الشخصي**: النوع، الطول، الوزن الحالي، الوزن المستهدف، الهدف، مستوى النشاط.'),
      PrivacyBlock(PrivacyBlockKind.bullet, '**السجلات الصحية**: الوزن، ضغط الدم، سكر الدم، المياه، النوم، جلسات الكارديو، الأدوية والجرعات، التاريخ المرضي.'),
      PrivacyBlock(PrivacyBlockKind.bullet, '**سجلات التغذية**: مدخلات الطعام (الاسم، الجرامات، السعرات، الوجبة، التاريخ)، وخطة الوجبات.'),
      PrivacyBlock(PrivacyBlockKind.bullet, '**ما يُرسل إلى خدمة الذكاء الاصطناعي**: رسائل المحادثة، التسجيلات الصوتية، نصوص وصور التقارير الطبية، صور الطعام، أرقام الباركود، القراءات المرسلة للتحليل، والأرقام المستخدمة في الخطة اليومية وتوصية المياه.'),
    ],
  ),
  PrivacySection(
    'أين تُحفظ',
    <PrivacyBlock>[
      PrivacyBlock(PrivacyBlockKind.bullet, '**على الجهاز**: كل ما سبق يُحفظ أولًا على الجهاز، بالإضافة إلى التذكيرات والإعدادات والصور المرفقة بالوجبات. جلسة الدخول (التوكن) محفوظة في التخزين الآمن للنظام.'),
      PrivacyBlock(PrivacyBlockKind.bullet, '**على الخادم**: عند تسجيل الدخول تُرسل بيانات الحساب والملف الشخصي والسجلات إلى خادم التطبيق المستضاف على Microsoft Azure. القراءات والسجلات تُرسل عند حفظها، وما لم يُرسل (بسبب انقطاع الاتصال أو تسجيل الخروج) يبقى على الجهاز حتى يُرسل.'),
      PrivacyBlock(PrivacyBlockKind.bullet, '**خدمة الذكاء الاصطناعي**: خدمة منفصلة تُستدعى عبر الخادم لترد على المحادثة، وتفرّغ الصوت، وتقرأ التقارير والصور، وتحدد الباركود، وتحسب الخطة اليومية وتوصية المياه. ما يصل إليها هو ما ذُكر في القائمة أعلاه، ويُرسل معه ما يلزم للحساب (مثل الوزن والطول والسن والنوع عند حساب توصية). المحادثة: تحتفظ الخدمة بآخر بضعة أدوار في ذاكرة التشغيل لمدة لا تتجاوز 30 دقيقة حتى يكون السؤال التالي مفهومًا في سياقه، وهي ليست سجلًا محفوظًا.'),
      PrivacyBlock(PrivacyBlockKind.bullet, '**التسجيل الصوتي**: يُرسل المقطع للتفريغ والقراءة فقط، دون حفظ الوجبة، حتى يؤكد المستخدم ما سُمع.'),
    ],
  ),
  PrivacySection(
    'من يرى البيانات',
    <PrivacyBlock>[
      PrivacyBlock(PrivacyBlockKind.bullet, 'المستخدم صاحب الحساب.'),
      PrivacyBlock(PrivacyBlockKind.bullet, 'القائمون على تشغيل خادم التطبيق وخدمة الذكاء الاصطناعي، بالقدر اللازم لتشغيل الخدمة وإصلاحها.'),
      PrivacyBlock(PrivacyBlockKind.bullet, 'لا يبيع التطبيق البيانات، ولا يحتوي على أي أدوات تحليلات أو إعلانات أو تتبّع من طرف ثالث (لا Firebase Analytics ولا Crashlytics ولا ما يشابهها).'),
    ],
  ),
  PrivacySection(
    'الحذف',
    <PrivacyBlock>[
      PrivacyBlock(PrivacyBlockKind.bullet, '**حذف الحساب**: من داخل التطبيق، الإعدادات ← الحساب ← حذف الحساب (يتطلب كلمة السر). يحذف الحساب وما خزّنه على الخادم.'),
      PrivacyBlock(PrivacyBlockKind.bullet, '**حذف بيانات الجهاز**: حذف التطبيق أو مسح بياناته يزيل النسخة المحلية. السجلات التي سبق إرسالها تبقى على الخادم إلى أن يُحذف الحساب أو تُحذف من داخل التطبيق.'),
    ],
  ),
  PrivacySection(
    'ما لا يفعله التطبيق',
    <PrivacyBlock>[
      PrivacyBlock(PrivacyBlockKind.bullet, 'لا يعمل في الخلفية لجمع بيانات الموقع. خطوات المشي تُقرأ من Health Connect على أندرويد فقط إذا منح المستخدم الإذن، ولا تُرسل إلى الخادم.'),
      PrivacyBlock(PrivacyBlockKind.bullet, 'لا يشارك البيانات مع أي طرف آخر غير الخادم وخدمة الذكاء الاصطناعي المذكورين.'),
      PrivacyBlock(PrivacyBlockKind.paragraph, 'لأي سؤال عن البيانات: قسم المساعدة داخل التطبيق.'),
    ],
  ),
];

const List<PrivacySection> privacySectionsEnglish = <PrivacySection>[
  PrivacySection(
    'What the app collects',
    <PrivacyBlock>[
      PrivacyBlock(PrivacyBlockKind.bullet, '**Account details**: name, email, phone number, date of birth, and a password. The password is never stored as written: the server keeps a hash of it, and the device may keep a hash for checking a sign-in when the server cannot be reached.'),
      PrivacyBlock(PrivacyBlockKind.bullet, '**Profile**: gender, height, current weight, target weight, goal, activity level.'),
      PrivacyBlock(PrivacyBlockKind.bullet, '**Health records**: weight, blood pressure, blood sugar, water, sleep, cardio sessions, medications and doses, medical history.'),
      PrivacyBlock(PrivacyBlockKind.bullet, '**Nutrition records**: food entries (name, grams, calories, meal, date) and the meal plan.'),
      PrivacyBlock(PrivacyBlockKind.bullet, '**What is sent to the AI service**: chat messages, voice recordings, lab report text and photos, food photos, barcode numbers, the readings sent for analysis, and the numbers used for the daily plan and the water target.'),
    ],
  ),
  PrivacySection(
    'Where it is stored',
    <PrivacyBlock>[
      PrivacyBlock(PrivacyBlockKind.bullet, '**On the device**: all of the above is written to the device first, together with reminders, settings and the photos attached to meals. The sign-in session (token) is kept in the system\'s secure storage.'),
      PrivacyBlock(PrivacyBlockKind.bullet, '**On the server**: while signed in, account details, profile and records are sent to the app\'s backend hosted on Microsoft Azure. Records are sent as they are saved; anything not sent yet (because of a lost connection or a signed-out session) stays on the device until it is.'),
      PrivacyBlock(PrivacyBlockKind.bullet, '**The AI service**: a separate service, called through the backend, that answers the chat, transcribes voice, reads lab reports and food photos, looks up barcodes, and works out the daily plan and the water target. It receives the items listed above, together with what the calculation needs (weight, height, age and sex, for example). Chat: the service keeps the last few turns in process memory for no longer than 30 minutes so the next question is understood in context. That is not a stored record.'),
      PrivacyBlock(PrivacyBlockKind.bullet, '**Voice recordings**: the clip is sent for transcription and reading only, with nothing logged, until the person confirms what was heard.'),
    ],
  ),
  PrivacySection(
    'Who can see it',
    <PrivacyBlock>[
      PrivacyBlock(PrivacyBlockKind.bullet, 'The person whose account it is.'),
      PrivacyBlock(PrivacyBlockKind.bullet, 'The people who operate the backend and the AI service, as far as running and fixing the service requires.'),
      PrivacyBlock(PrivacyBlockKind.bullet, 'The app does not sell data and contains no third-party analytics, advertising or tracking SDKs (no Firebase Analytics, no Crashlytics, nothing of that kind).'),
    ],
  ),
  PrivacySection(
    'Deletion',
    <PrivacyBlock>[
      PrivacyBlock(PrivacyBlockKind.bullet, '**Delete the account**: in the app, Settings → Account → Delete account (the password is required). This deletes the account and what it stored on the server.'),
      PrivacyBlock(PrivacyBlockKind.bullet, '**Delete the device copy**: uninstalling the app or clearing its data removes the local copy. Records already sent stay on the server until the account is deleted or they are deleted in the app.'),
    ],
  ),
  PrivacySection(
    'What the app does not do',
    <PrivacyBlock>[
      PrivacyBlock(PrivacyBlockKind.bullet, 'It does not run in the background collecting location. Step counts are read from Health Connect on Android only when the person grants the permission, and are not sent to the server.'),
      PrivacyBlock(PrivacyBlockKind.bullet, 'It does not share data with anyone other than the backend and the AI service named above.'),
      PrivacyBlock(PrivacyBlockKind.paragraph, 'For any question about your data: the Help section inside the app.'),
    ],
  ),
];
