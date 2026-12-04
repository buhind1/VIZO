# VIZO

منصة لحجز المصورين المحترفين في جميع إمارات الدولة: يستعرض العميل أعمال المصورين وأسعارهم ومواعيدهم، ثم يحجز جلسته ويدفع من داخل التطبيق.

*A marketplace for discovering and booking professional photographers across the UAE.*

- الهندسة التقنية والقرارات المعتمدة: [docs/architecture.md](docs/architecture.md)
- **المعاينة المباشرة:** https://buhind1.github.io/VIZO/ (افتحها في Safari على الـ iPhone، ثم مشاركة ← "إضافة إلى الشاشة الرئيسية" لتعمل بملء الشاشة مثل التطبيق). تتحدث تلقائياً مع كل دمج في `main`.

## هيكل المستودع

| المجلد | المحتوى |
|---|---|
| `apps/mobile` | تطبيق الجوال (iOS و Android) للعملاء والمصورين |
| `apps/admin` | لوحة الإدارة (Flutter Web) |
| `packages/vizo_core` | النماذج والإعدادات المشتركة |
| `packages/vizo_ui` | نظام التصميم: الألوان والمسافات والثيم وعناصر الواجهة |
| `supabase` | قاعدة البيانات (migrations) واختباراتها وإعدادات Supabase |

## المتطلبات

- Flutter **3.50.1** (يُفضَّل تثبيته عبر [FVM](https://fvm.app)، والإصدار محدد في `.fvmrc`)
- [Supabase CLI](https://supabase.com/docs/guides/cli) و Docker لتشغيل قاعدة البيانات محلياً
- لبناء iOS: جهاز Mac مع Xcode 26
- لبناء Android: Android Studio و Android SDK 36

## التشغيل لأول مرة

```bash
# 1) تثبيت الحزم لكل المشروع
flutter pub get

# 2) إنشاء مجلدات iOS و Android (مرة واحدة فقط)
cd apps/mobile
flutter create . --org ae.vizo --project-name vizo_mobile --platforms android,ios
cd ../admin
flutter create . --org ae.vizo --project-name vizo_admin --platforms web
cd ../..

# 3) تشغيل قاعدة البيانات محلياً
supabase start          # يطبع الرابط والمفتاح العام (Publishable key)

# 4) إعداد ملف البيئة
cp apps/mobile/env/dev.example.json apps/mobile/env/dev.json
# ضع المفتاح العام في dev.json
# على محاكي Android استخدم http://10.0.2.2:54321 بدلاً من 127.0.0.1

# 5) توليد ملفات الترجمة ثم التشغيل
cd apps/mobile
flutter gen-l10n
flutter run --dart-define-from-file=env/dev.json
```

> بعد `flutter create` أضف إلى `ios/Runner/Info.plist` سبب الوصول للصور
> (`NSPhotoLibraryUsageDescription`) بالعربية والإنجليزية، لأن رفع صور الأعمال يحتاجه.
>
> بعد `flutter create` غيّر معرّف التطبيق إلى `ae.vizo.app` في
> `android/app/build.gradle.kts` (applicationId) وفي Xcode (Bundle Identifier).

يمكن تشغيل التطبيق أيضاً بدون Supabase (`flutter run` فقط)، وسيعرض بيانات تجريبية مع شريط "وضع التطوير".

## إعداد إيميل رمز الدخول في Supabase (مرة واحدة)

في لوحة Supabase: **Authentication ← Emails ← Templates**، وفي القالبين **Magic link** و**Confirm signup**
ضع الموضوع `رمز الدخول إلى VIZO | Your VIZO code` والمحتوى من الملف `supabase/templates/otp_code.html`
(أو على الأقل نصاً يحتوي `{{ .Token }}`)، حتى يصل للمستخدم رمز من 6 أرقام بدل رابط.

## الاختبارات

```bash
flutter analyze
(cd packages/vizo_core && flutter test)
(cd packages/vizo_ui && flutter test)
(cd apps/mobile && flutter test)
(cd apps/admin && flutter test)
supabase test db        # اختبارات قاعدة البيانات وسياسات الأمان
```

تعمل هذه الاختبارات تلقائياً على GitHub مع كل Pull Request.

## قواعد العمل

- لا تُرفع أي مفاتيح سرية إلى المستودع. ملفات `env/*.json` مستثناة، ويُرفع منها فقط `*.example.json`.
- أي تغيير على قاعدة البيانات يكون ملف migration جديداً في `supabase/migrations`، ولا تُعدَّل الملفات القديمة.
- كل نص يظهر للمستخدم يُضاف بالعربية والإنجليزية في `apps/mobile/lib/l10n`.
- في التصميم استخدم `EdgeInsetsDirectional` و `start`/`end` بدلاً من `left`/`right` حتى يعمل اتجاه RTL بشكل صحيح.
