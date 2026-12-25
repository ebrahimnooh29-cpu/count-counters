# حساب العدادات (Count Counters)

تطبيق Flutter متكامل لإدارة وحساب استهلاك وفاقد المياه عبر ثلاث مراحل متتابعة وقراها، مع **تقارير شهرية وسنوية كاملة وترحيل شهري وسنوي** وحفظ محلي دائم وتصدير CSV ونسخ احتياطي JSON.

## أبرز المزايا
- **المراحل الثلاث والقرى:** حساب الفارق الرئيسي، الصافي حسب قاعدة الخصم القابلة للتخصيص (`mainDiff` / `villagesDiff` / `none`)، **فاقد الخط الرئيسي** (قبل عدادات القرى)، وفاقد القرى، والفاقد الكلي الشامل.
- **التقرير الشهري:** ملخص تنفيذي، أشرطة تقدم ملوّنة حسب حد التنبيه، تفاصيل كل مرحلة وجدول القرى، مشاركة نصية + تصدير CSV بترميز UTF-8 BOM.
- **الترحيل الشهري:** حفظ فاتورة الشهر في السجل مع خيار ترحيل القراءات الحالية كسابقة للشهر التالي وتصفير وحدات المشتركين.
- **التقرير السنوي والترحيل/الإقفال السنوي:** تجميع كل أشهر السنة، أفضل/أعلى شهر في الفاقد، جدول الأشهر، إجماليات المراحل والقرى خلال السنة، إقفال وأرشفة السنة مع ترحيل القراءات إلى يناير السنة التالية.
- **المقارنة:** مقارنة أي فاتورتين شهريتين (مع نسخ/مشاركة نص + CSV) ومقارنة سنتين.
- **دعم الأرقام العربية:** يقبل التطبيق إدخال الأرقام العربية الهندية (`١٢٣٤٫٥`) تلقائياً.
- **النسخ الاحتياطي والاستعادة:** تصدير/نسخ/استعادة جميع البيانات بصيغة JSON.

## الرفع عبر Termux إلى GitHub (`ebrahimnooh29-cpu/count-counters`)

1. أنشئ مستودعاً جديداً فارغاً باسم `count-counters` في حساب `ebrahimnooh29-cpu` على GitHub.
2. فك الضغط في مجلد التحميلات ثم انسخه لمساحة Termux المنزلية حتى تعمل صلاحيات التنفيذ بسلاسة:
```bash
termux-setup-storage
pkg update -y && pkg install -y unzip git openjdk-17
rm -rf ~/count-counters
unzip ~/storage/downloads/count-counters-flutter.zip -d ~/
mv ~/count-counters ~/count-counters 2>/dev/null || true
cd ~/count-counters
```
3. ارفع الملفات إلى GitHub:
```bash
chmod +x generate_keystore.sh upload_to_github.sh
bash upload_to_github.sh
```
> ملاحظة: عند طلب كلمة المرور في `git push` استخدم **Personal Access Token** من GitHub مع تفعيل صلاحية `repo` و`workflow` (لرفع `.github/workflows/build_apk.yml`).

## توليد Keystore وإضافة التوقيع الرسمي (اختياري للبناء التجريبي، ومطلوب للإصدار النهائي)
- حتى بدون إضافة Secrets سيعمل GitHub Actions تلقائياً ويبني لك ملف APK تجريبي جاهز للتثبيت.
- لتفعيل التوقيع الرسمي وإنتاج `APK` موقع + `AAB` + بصمات `SHA-256`:
```bash
cd ~/count-counters
bash generate_keystore.sh
```
ثم أضف الأسرار الأربعة في GitHub: `Settings → Secrets and variables → Actions → New repository secret`:
- `ANDROID_KEYSTORE_BASE64`
- `KEYSTORE_PASSWORD`
- `KEY_ALIAS`
- `KEY_PASSWORD`

## إصدار نسخة جديدة في GitHub Releases
```bash
git tag v1.0.0
git push origin main --tags
```
بعد انتهاء البناء ستجد الملفات في **Actions → Artifacts** وفي **Releases** (مع `SHA256SUMS.txt`).
