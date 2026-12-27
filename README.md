# تطبيق القرانولا — Granola App

تطبيق أندرويد (Flutter) لإدارة مشروع قرانولا صغير: حاسبة وصفات دقيقة بالجرام،
وصفات، عبوات، عملاء، طلبات، مدفوعات، مخزون وفواتير، تقارير رصيد وربح،
تصدير CSV/تقرير، وتذكير وإشعارات داخل التطبيق.

- **الخطة الكاملة:** `../granola-app-full-plan.md`
- **الأسعار والحسبة:** `../granola-pricing.md` (فواتير 27 ديسمبر 2026)
- **البيئة:** `../android-env/SETUP.md`

## الحاسبة — القاعدة الذهبية

- الأساس المرجعي (200غ): شوفان 50، بذور يقطين 30، دوار الشمس 25، لوز 30،
  سمسم أبيض 20، عين الجمل 30، سمسم أسود 15، زيت جوز هند 30 مل.
- **عامل التكبير = شوفان_جديد / 50** — كل المكونات تُضرب في نفس العامل
  (بنفس النسبة الإجمالية)، وليس +1غ لكل مكون.
  مثال: شوفان 50 → 51 (+2%): يقطين 30 → 30.6، دوار الشمس 25 → 25.5،
  لوز 30 → 30.6، سمسم أبيض 20 → 20.4، عين جمل 30 → 30.6،
  سمسم أسود 15 → 15.3، زيت 30 → 30.6 مل، الأساس 200 → 204غ.
- زيادة أو نقصان الجرامات يعيد حساب كل شيء تلقائياً: الجرامات، التكلفة،
  سعر الجرام، تكلفة العبوة، الربح.
- سعر الجرام (من فواتير اليوم): سادة 14.77، زبيب + دبس 14.74،
  شوكولاتة وسط 15.76، فواكه مجففة 17.27.
- إذا تغيّر سعر أي صنف في الفواتير، تتغير كل الحسابات، وبالتالي يجب
  مراجعة العروض وأسعار البيع.

## العبوات

| العبوة | السعة | سعر البيع |
|---|---:|---:|
| دائرية | 140غ | 6,000 |
| طويلة | 100غ | 5,000 |
| كيس بني | 160غ | 8,000 |
| كيس شفاف (مجموعة 5 × 35غ) | 175غ | 3,500 |

## السيرفر — Appwrite (مجاني)

- `lib/appwrite_config.dart` فيه عناصر نائبة (PLACEHOLDER) فقط — **لا توجد
  بيانات اعتماد حقيقية**.
- عند إنشاء مشروع Appwrite Cloud المجاني: أنشئ قاعدة `granola` وجداول
  `ingredients, recipes, packages, customers, orders, invoices, payments, settings`
  حسب خطة التطبيق §4، ثم ضع القيم الحقيقية في `appwrite_config.dart`.
- طبقة التقارير فوق Appwrite تجمع المبيعات والربح والرصيد، لأن قاعدة
  Appwrite ليست SQL كاملة.
- **واتساب (بدون WhatsApp Business API):** حمزة يحوّل رسالة الأوردر من
  واتساب العميل إلى دردشته مع Muse، وMuse يقيّدها ويرفعها إلى Appwrite،
  والتطبيق ينزّلها بالمزامنة. لا يوجد وصول مباشر من Muse إلى واتساب
  العميل أو إلى جوال حمزة.

## البناء — لماذا GitHub Actions؟

البناء المحلي في جهاز Muse **غير موثوق**: الذاكرة الفاضية ~500MB فقط،
وGradle daemon ينقطع بخطأ `Broken pipe` (انظر `../android-env/SETUP.md` §6).
لذلك البناء الموثوق هو **GitHub Actions** — سيرفر GitHub يبني APK بذاكرة كافية.

### خطوات الحصول على APK (يحتاج حساب GitHub)

1. أنشئ حساب GitHub (مجاني) إن لم يكن لديك.
2. أنشئ مستودعاً جديداً (Repository) — **عام (Public)** للدقائق المجانية
   غير المحدودة، أو **خاص (Private)** ضمن 2,000 دقيقة بناء مجانية شهرياً.
3. ارفع هذا المشروع إلى المستودع:
   ```bash
   git init
   git add .
   git commit -m "Granola app v1"
   git branch -M main
   git remote add origin https://github.com/<اسمك>/<المستودع>.git
   git push -u origin main
   ```
4. افتح تبويب **Actions** في المستودع — سيعمل البناء تلقائياً عند كل Push.
5. بعد نجاح البناء، افتح تشغيل الـ Workflow، ونزّل ملف **granola-app-debug**
   من قسم Artifacts — هذا هو APK، ثبّته على جوالك الأندرويد.
6. ملاحظة: لا توجد مفاتيح توقيع في هذا المشروع؛ البناء الحالي Debug فقط.
   الـ Release الموقّع يُضاف لاحقاً.

### البناء المحلي (اختياري، غير مضمون في هذا الجهاز)

```bash
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export ANDROID_HOME=$HOME/workspace/android-env/sdk
export ANDROID_SDK_ROOT=$HOME/workspace/android-env/sdk
export GRADLE_USER_HOME=/home/hatch/.gradle
export PATH=$HOME/workspace/android-env/flutter/bin:$JAVA_HOME/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH
cd granola-app
flutter pub get
flutter analyze
flutter test
flutter build apk --debug   # قد يفشل محلياً بسبب الذاكرة — استخدم GitHub Actions
```

## الحالة الحالية

- ✅ مشروع Flutter 3.50.4 كامل (المرحلة 1 + نواة المرحلة 2)
- ✅ `flutter analyze`: لا أخطاء (ملاحظات info فقط عن إهمال material.dart في Flutter 3.50)
- ✅ `flutter test`: 7 اختبارات للحاسبة ناجحة (14.77 / 14.74 / 15.76 / 17.27 + التكبير)
- ✅ GitHub Actions workflow جاهز (`.github/workflows/build-apk.yml`)
- ⏳ Appwrite: عناصر نائبة فقط — يحتاج مشروع Appwrite حقيقي للمزامنة
- ⏳ تصدير PDF/Excel كملفات: حالياً نسخ CSV (لـ Excel) وتقرير نصي (للطباعة/PDF) —
  حزمة pdf تُضاف في المرحلة التالية
- ⏳ الإشعارات الفورية عبر Appwrite: التذكير داخل التطبيق موجود؛ الفورية
  تُفعَّل بعد ربط Appwrite
- ⏳ وصفة الزعتر: الكمية والسعر لم يحددا بعد (عنصر نائب في التطبيق)
- ⏳ متوسط الأتعاب للعبوة: لم يحدد بعد (0 في الإعدادات)
- ⏳ APK: لم يُبنَ محلياً (ذاكرة) — يُبنى عبر GitHub Actions

## التصميم — حَبّة
- الألوان: كريمي #F7F3E8، أخضر داكن #2F4A1E، ذهبي #D9A441 فقط.
- الخط: Cairo Bold 900 مضمّن كأصل (assets/fonts/Cairo-Bold.ttf)، و Tajawal بديل؛
  google_fonts مضبوط على عدم التحميل من الإنترنت.
- المكتبات: google_fonts، flutter_animate، animations، cached_network_image،
  shimmer، lottie، flex_color_scheme، flutter_svg، phosphor_flutter،
  getwidget، liquid_glass_widgets (بطاقات زجاجية GlassCard).
- نظام التصميم في lib/theme.dart: ألوان، أنماط نص Cairo Bold، بطاقات
  زجاجية/بيضاء، صورة البطل (منتجات حَبّة)، حركات متدرجة للقوائم،
  نبض للزر الذهبي، انتقال FadeThrough بين الشاشات.
- الشريط السفلي RTL: الرئيسية يميناً، ثم الحاسبة، الوصفات، العبوات،
  العملاء، الطلبات، المخزون، التقارير، الإعدادات يساراً.
- أيقونة التطبيق: شعار حَبّة (assets/logo-habba-icon.png).
