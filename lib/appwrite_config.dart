// إعدادات Appwrite — عناصر نائبة (PLACEHOLDERS) فقط.
// لا توجد بيانات اعتماد حقيقية هنا. عند إنشاء مشروع Appwrite Cloud المجاني:
// 1. أنشئ مشروعاً في https://cloud.appwrite.io
// 2. أنشئ قاعدة بيانات باسم granola، وجداول حسب خطة التطبيق §4
//    (ingredients, recipes, packages, customers, orders, invoices, payments, settings)
// 3. ضع القيم الحقيقية هنا بدل PLACEHOLDER، ولا تنشرها في مستودع عام.
// طبقة التقارير: دوال تجميع فوق Appwrite تحسب المبيعات والربح والرصيد،
// لأن قاعدة Appwrite ليست SQL كاملة (انظر granola-app-full-plan.md §2).

class AppwriteConfig {
  static const String endpoint = 'https://cloud.appwrite.io/v1'; // PLACEHOLDER
  static const String projectId = 'YOUR_APPWRITE_PROJECT_ID'; // PLACEHOLDER
  static const String databaseId = 'granola'; // PLACEHOLDER
  static const String apiKey =
      'YOUR_APPWRITE_API_KEY'; // PLACEHOLDER — لا تضع مفتاحاً حقيقياً في الكود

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
      projectId != 'YOUR_APPWRITE_PROJECT_ID' &&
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
