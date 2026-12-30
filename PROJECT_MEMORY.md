# ذاكرة مشروع تطبيق تكة (TAKKA)

## 1. بيانات أساسية
- **اسم التطبيق:** TAKKA (تم تغييره من FixHub)
- **المسار المحلي:** `E:\takka_app`
- **الطابعة المعتمدة:** Xprinter 807 (حراري 80mm — عرض طباعة فعلي 72mm)
- **الإصدار الحالي المثبت:** `v1.0.34`
- **الإصدار القادم للرفع:** `v1.0.35`

## 2. قاعدة اسم المحل (مهمة جداً)
- التطبيق **عام لأي ورشة** مش مخصص لمحل واحد.
- أي مستخدم يسجل اسم ورشته في الإعدادات لازم يظهر اسمه هو في الطباعة والواتساب (`settings.shopName`).
- القيمة الافتراضية (Fallback) لو الإعدادات فاضية أو `null`: **`مركز الصيانة`** (وليس اسم محل محدد).

## 3. حالة ملفات الطباعة والواتساب (لتجهيز v1.0.35)
- `lib/core/utils/thermal_receipt_printer.dart` — تم تكبير الخط وتصغير الإيصال (يحتاج التأكد أن الـ Fallback هو `'مركز الصيانة'`).
- `lib/core/utils/whatsapp_receipt_helper.dart` — تم المراجعة (يحتاج التأكد أن الـ Fallback هو `'مركز الصيانة'`).
- `lib/features/daily_ledger/presentation/pages/daily_ledger_page.dart` — تم تمرير `settings` لـ `printRepairReceipt`.
- `lib/features/home/presentation/pages/home_dashboard_page.dart` — **متبقي:** تمرير `settings` لـ `printRepairReceipt`.