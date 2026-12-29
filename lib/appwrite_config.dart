// إعدادات Appwrite.
// المفتاح السري (API Key) يُمرَّر وقت البناء فقط عبر --dart-define،
// ولا يُكتب في أي ملف داخل المستودع العام:
//   flutter test/build --dart-define=APPWRITE_API_KEY=<key>
// في GitHub Actions يُقرأ من Secret باسم APPWRITE_API_KEY (انظر build-apk.yml).
// نسخة محلية للمفتاح: appwrite_key.txt (غير متتبَّع في Git).
// طبقة التقارير: دوال تجميع فوق Appwrite تحسب المبيعات والربح والرصيد،
// لأن قاعدة Appwrite ليست SQL كاملة (انظر granola-app-full-plan.md §2).

class AppwriteConfig {
  static const String endpoint = 'https://cloud.appwrite.io/v1';
  static const String projectId = '6b32a612003c80d5d72b';
  static const String databaseId = 'granola';

  /// يُحقن وقت البناء عبر --dart-define=APPWRITE_API_KEY (أو سر GitHub Actions).
  /// فارغ افتراضياً ⇒ المزامنة معطّلة بنعومة بدل الانهيار.
  static const String apiKey =
      String.fromEnvironment('APPWRITE_API_KEY', defaultValue: '');

  static const Map<String, String> collections = {
    'ingredients': 'ingredients',
    'recipes': 'recipes',
    'packages': 'packages',
    'customers': 'customers',
    'orders': 'orders',
    'invoices': 'invoices',
    'payments': 'payments',
    'settings': 'settings',
  };

  static bool get isConfigured =>
      projectId.isNotEmpty &&
      projectId != 'YOUR_APPWRITE_PROJECT_ID' &&
      apiKey.isNotEmpty &&
      apiKey != 'YOUR_APPWRITE_API_KEY';
}

/// تدفق واتساب المعتمد (بدون WhatsApp Business API):
/// حمزة يحوّل رسالة الأوردر من واتساب العميل إلى دردشته مع Muse،
/// Muse يقيّد الأوردر (الاسم، الوصفة، العبوة، الكمية، المدفوع، الباقي)
/// ويرفعه إلى Appwrite، والتطبيق ينزّله بالمزامنة عند فتحه.
/// لا يوجد وصول مباشر من Muse إلى واتساب العميل أو إلى جوال حمزة.
class WhatsAppFlow {
  static const String note =
      'حوّل الأوردر إلى Muse في واتساب، وسيُسجَّل في التطبيق عبر Appwrite.';
}
