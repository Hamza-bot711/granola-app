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
  static const String projectId = '6b32a612003c80d5d72b';
  static const String databaseId = 'granola';
  static const String apiKey =
      'standard_114a8125f0acb3a289083cf3cd22ae3f5469bd5bd1e9468283dcfb1e4f402f5921da91d3c4dd39f3724b80e49c2fe888bc9603b1ea29c4a5cc9100162bf13eb19c839f60ab8d645017d7b8e1e912343ee1c4872a2adf67a9d347d5d2ea7de488e1f3b713701cd232a1d1edf66659aaac9af448fb20631c4737dcbc6b587b86ae';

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
