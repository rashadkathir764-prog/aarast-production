# جوانب dependencies

- القاعدة: 05b3ca83c، والإنتاج a3e6fe82d، والتاريخ 2026-11-30

### NEW-840: غلاف Gradle بلا بصمة للتوزيع، وبناء أندرويد بلا تحقق من بصمات المكتبات
- الجزء: أمان المكتبات وسلسلة التوريد
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-dependencies/result.txt
- الملفات: `mobile/android/gradle/wrapper/gradle-wrapper.properties:1-5`، `mobile/android/settings.gradle.kts`، `mobile/android/build.gradle.kts`
- السبب الجذري: الملف يحدد `distributionUrl` فقط بلا `distributionSha256Sum`، فلا يُتحقق من zip التوزيع عند بناء المطوّر والإصدار. (وظيفة `android-release-guard` في `ci.yml:196-221` تنزّل `gradle-8.14-bin.zip` وتتحقق من sha256 لكن من ملف `.sha256` الذي يجلبه `curl` من الموقع نفسه، فمن يبدّل الملفين معًا يمر؛ هذا تحقق ضعيف لا يحل محل بصمة مثبتة في المستودع، ولا يمس الغلاف.) ولا `verification-metadata.xml` ولا `dependencyLocking`، فالمكتبات (142 إحداثية فريدة في `releaseRuntimeClasspath`) تُحل من google وmavenCentral بلا فحص بصمة، وأي تبديل في المصدر يدخل APK الإصدار دون اكتشاف. لا بوابة تبني APK الإصدار.
- الحل الجذري: إضافة `distributionSha256Sum` للإصدار 8.14، وتوليد `gradle/verification-metadata.xml` بـ`gradle --write-verification-metadata sha256` ومراجعته وحفظه، والتحقق من بصمة `gradle-wrapper.jar`.
- الدليل: `grep -c distributionSha256Sum mobile/android/gradle/wrapper/gradle-wrapper.properties` يعطي 0، وكذلك في a3e6fe82d؛ `find mobile/android -name verification-metadata.xml` لا يعطي شيئًا.
- إثبات الإغلاق: `grep distributionSha256Sum` يجد السطر، ووجود `verification-metadata.xml`، ونجاح `gradlew :app:assembleRelease` معه.
- المرحلة: P-RELEASE
- معيار القبول: بناء الإصدار يفشل إذا تغيرت بصمة توزيع Gradle أو أي مكتبة عن المسجل.

### NEW-841: لا فحص آلي دائم لثغرات مكتبات أندرويد، ولا فحص OSV لمكتبات Flutter في CI
- الجزء: أمان المكتبات وسلسلة التوريد
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-dependencies/osv-pub.txt
- الملفات: `.github/workflows/ci.yml:245-254`، `scripts/gates.mjs:89`، `.github/dependabot.yml`
- السبب الجذري: الفحص الآلي يغطي npm (`npm audit` في CI وفي `gates --full`) وصور الخادم واللوحة (trivy) فقط. `dependabot.yml:14-18` يضم نظام `pub` على `/mobile` فمكتبات Flutter (148 hosted في `pubspec.lock`) لها تنبيه أمني من GitHub إن فُعِّلت التنبيهات الأمنية في إعدادات المستودع (لم يُتحقق منه)، لكن كل الإعدادات `open-pull-requests-limit: 0`. الباقي فعلًا: لا نظام `gradle` في dependabot، فمكتبات أندرويد (142 إحداثية) بلا أي متابعة، ولا فحص OSV أو ما يعادله في CI ولا في البوابات لأي من الجوال. فحص 2026-11-30 عبر OSV يعطي 0 إصابة لكنه فحص يدوي لمرة واحدة.
- الحل الجذري: خطوة CI تقرأ قائمة Gradle (و`pubspec.lock`) وتستعلم OSV (أو أداة osv-scanner مثبتة بالبصمة) وتفشل على HIGH وCRITICAL، وإضافة بيئة gradle إلى dependabot، والتحقق من تفعيل التنبيهات الأمنية في المستودع.
- الدليل: `grep -nE "osv|gradle" .github/dependabot.yml .github/workflows/*.yml scripts/gates.mjs` لا يعطي فحص ثغرات لمكتبات أندرويد.
- إثبات الإغلاق: تشغيل CI على فرع فيه إصدار ضعيف معروف (مثل `http 0.12.0`) يفشل الفحص.
- المرحلة: P-RELEASE
- معيار القبول: كل دفعة تفحص مكتبات الجوال والأندرويد، ويفشل الفحص على ثغرة عالية أو حرجة.

### NEW-842: حزمة `pause@0.0.1` بلا حقل ترخيص في بياناتها، وترخيصها MIT في ملف README فقط
- الجزء: أمان المكتبات وسلسلة التوريد
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-dependencies/licenses-npm-summary.txt
- الملفات: `backend/package-lock.json` (`node_modules/pause`، تبعية لـ`passport`)، `backend/node_modules/pause/package.json`، `backend/node_modules/pause/Readme.md:6-8`
- السبب الجذري: `package.json` للحزمة بلا `license` ولا ملف `LICENSE` في الحزمة (الملفات: `.npmignore` و`History.md` و`Makefile` و`Readme.md` و`index.js` و`package.json`)، لكن `Readme.md` يحمل نص «The MIT License». فالترخيص المقيِّد مستبعد، والنقص أن أداة الجرد لا تراه فتعدّها بلا ترخيص.
- الحل الجذري: تسجيل استثناء مكتوب في جرد التراخيص بأن `pause@0.0.1` ترخيصه MIT من README، ليمر الجرد الآلي دون تنبيه كاذب.
- الدليل: `grep -n "License" backend/node_modules/pause/Readme.md` يعطي «The MIT License»، و`package.json` بلا حقل `license`.
- إثبات الإغلاق: جرد التراخيص بلا حزمة «NONE» غير مفسَّرة.
- المرحلة: P-RELEASE
- معيار القبول: لا حزمة بلا ترخيص معروف في ما يُشحن.

### NEW-843: صور بلا بصمة في `docker-compose.yml` المحلي وفي مختبر OpenWA
- الجزء: أمان المكتبات وسلسلة التوريد
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق: الملفان للتطوير المحلي وللمختبر، لا للنشر
- المصدر: evidence/aspect-dependencies/result.txt
- الملفات: `docker-compose.yml:5`، `docker-compose.yml:23`، `deploy/openwa-otp-lab/docker-compose.yml:5`، `deploy/openwa-otp-lab/docker-compose.yml:23`، `deploy/openwa-otp-lab/docker-compose.yml:54`
- السبب الجذري: `postgres:16-alpine` و`redis:7-alpine` و`aarast/openwa-otp:v0.8.16-f7b8334` بوسم لا ببصمة، بينما كل ملفات النشر الأخرى مثبتة بـ`@sha256`. ولا تغطي dependabot ملفات `deploy/`.
- الحل الجذري: تثبيت الصور بالبصمة نفسها المستعملة في `deploy/staging/docker-compose.yml`.
- الدليل: `grep -nE "image:" docker-compose.yml deploy/openwa-otp-lab/docker-compose.yml` يظهر أسطرًا بلا `@sha256`.
- إثبات الإغلاق: الأمر نفسه لا يظهر صورة خارجية بلا `@sha256`.
- المرحلة: P-RELEASE
- معيار القبول: كل صورة خارجية في كل ملفات compose مثبتة بالبصمة.

### NEW-844: حاويات اللوحة والموقع العام ووسائط OpenWA تعمل كجذر بلا تقييد
- الجزء: أمان المكتبات وسلسلة التوريد
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-dependencies/trivy-summary.txt
- الملفات: `admin-web/Dockerfile:24`، `deploy/public-site/Dockerfile:14`، `deploy/media/Dockerfile:25`، `deploy/aws/openwa-link/Dockerfile:1`، `deploy/aws/compose.yml`، وفي staging: `deploy/staging/public-site/Dockerfile:17` و`deploy/staging/openwa/Dockerfile:5` (و`USER root` صريح في `:15`)
- السبب الجذري: trivy config يعطي DS-0002 (HIGH) للأربعة، ولملفي staging (بيئة تجربة لا تخدم المستخدمين، فخطورتها أدنى لكنها تنسخ النمط نفسه إلى الإنتاج): لا `USER` في الملفات، ولا `user:` ولا `read_only` ولا `cap_drop` في `compose.yml`. صورة الخادم وحدها تعمل بمستخدم `node` (`backend/Dockerfile:78`). والمحتوى nginx ثابت خلف Caddy، فالأثر محدود إلى أن تقع ثغرة في nginx.
- الحل الجذري: صور nginx بلا امتياز (`nginxinc/nginx-unprivileged` أو `USER` مع منفذ فوق 1024) و`cap_drop: [ALL]` و`read_only: true` في compose.
- الدليل: `grep -nE "^USER" admin-web/Dockerfile deploy/public-site/Dockerfile deploy/media/Dockerfile deploy/aws/openwa-link/Dockerfile` لا يعطي شيئًا.
- إثبات الإغلاق: `trivy config` على المسارات نفسها لا يعطي DS-0002.
- المرحلة: P-RELEASE
- معيار القبول: لا حاوية نشر تعمل بجذر دون سبب مكتوب.

### NEW-845: صورتا الموقع العام وOpenWA تُصدَران بلا فحص ثغرات، والصورة المحلية للموقع العام فيها CRITICAL و40 HIGH
- الجزء: أمان المكتبات وسلسلة التوريد
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-dependencies/trivy-summary.txt
- الملفات: `.github/workflows/release-images.yml:36-70`، `.github/workflows/ci.yml:44-70`
- السبب الجذري: يبني `release-images.yml` أربع صور (backend وadmin-web وpublic-site وopenwa-link) ويفحص trivy اثنتين فقط (`for image in aarast-backend aarast-admin-web`، السطر 64، وحلقة الحفظ في 75 أربع)، وكذلك `ci.yml:44-70`؛ والحال نفسه في a3e6fe82d. `deploy/aws/release-contract.test.mjs:130` يتحقق من `--severity HIGH,CRITICAL` فقط لا من عدد الصور المفحوصة. وفوق ذلك `deploy/public-site/Dockerfile` بلا `apk upgrade` (بخلاف `backend/Dockerfile:58` و`admin-web/Dockerfile:43` و`deploy/media/Dockerfile:20,26`) وقاعدته `nginx:1.31.3-alpine@sha256:7068961d...` هي نفسها اليوم وعند 4d53267ef، فبناء اليوم يعيد حزم ألباين نفسها (استنتاج من الملفات لا من بناء). `trivy image` على صورة الموقع العام المحلية (aarast-staging-invite) أعطى CRITICAL في brotli-libs و40 HIGH (curl وlibexpat وlibxml2 وpcre2 وlibuuid). الخطورة متوسطة بأساس أن قاعدة المشروع في `ci.yml` تفشل على HIGH وCRITICAL ولأن الموقع عام على الإنترنت؛ وقابلية الوصول لم تُقيَّم (nginx يخدم ملفات ثابتة خلف Caddy، وكثير من هذه المكتبات لا تُحمَّل في مسار الخدمة).
- الحل الجذري: قاعدة أحدث مثبتة ببصمة جديدة، أو `apk upgrade --no-cache` في `deploy/public-site/Dockerfile` كالصور الأخرى، وإدخال صورتي الموقع العام وopenwa-link في حلقة trivy في الملفين.
- الدليل: `grep -n "for image in" .github/workflows/release-images.yml` يعطي صورتين في حلقة الفحص وأربعًا في حلقة الحفظ.
- إثبات الإغلاق: سجل CI لـ`release-images` فيه `trivy image` لأربع صور، ونجاحه.
- المرحلة: P-RELEASE
- معيار القبول: كل صورة تُنشر مفحوصة بـtrivy بلا HIGH أو CRITICAL.

### NEW-846: تراخيص 137 من 142 مكتبة أندرويد في ما يُشحن لم تُتحقق
- الجزء: أمان المكتبات وسلسلة التوريد
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: evidence/aspect-dependencies/licenses-maven-summary.txt
- الملفات: `mobile/android/app/build.gradle.kts`، `mobile/android/settings.gradle.kts`
- السبب الجذري: ذاكرة Gradle المحلية (`~/.gradle/caches/modules-2/files-2.1`) تحمل ملفات `.pom` لـ5 مكتبات فقط (منها 3 بترخيص Android SDK License)، والباقي aar وjar بلا POM. وخطة المرحلة صفر تحدد مصدر الفحص بالملفات المحلية، فلم تُجلب POM من google وmavenCentral. فلا يُعرف أن بين الـ137 (androidx وio.flutter وio.sentry وkotlin وokio) ترخيصًا مقيِّدًا.
- الحل الجذري: في P-RELEASE، جرد التراخيص من POM كل إحداثية بعد بناء بتنزيل مسموح، أو أداة جرد على Gradle (مثل ملحق تراخيص مثبت)، وحفظ الناتج في الأدلة.
- الدليل: `licenses-maven-summary.txt`: `not-verified: no pom in cache` لـ137.
- إثبات الإغلاق: `licenses-maven.json` فيه ترخيص لكل الإحداثيات الـ142 ولا GPL ولا AGPL ولا «بلا ترخيص».
- المرحلة: P-RELEASE
- معيار القبول: كل مكتبة في `releaseRuntimeClasspath` لها ترخيص مقروء من POM، ولا مقيِّد بينها.

### NEW-847: تثبيت Docker وAWS CLI على خادم AWS بلا تحقق من البصمة أو التوقيع
- الجزء: أمان المكتبات وسلسلة التوريد
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-dependencies/result.txt
- الملفات: `deploy/aws/server.yaml:235`، `deploy/aws/server.yaml:243-245`، `deploy/media/Dockerfile:15-16`
- السبب الجذري: سكربت الإقلاع يجلب مفتاح GPG لـdocker.com بـ`curl` دون بصمة متوقعة، ويثبّت `docker-ce` وغيرها دون إصدار، ويجلب `awscli-exe-linux-x86_64.zip` ويشغّل `/tmp/aws/install` كجذر بلا توقيع ولا sha256. المصدر موثوق عبر TLS، لكن أي تبديل عند المصدر يصل إلى الخادم بصلاحية جذر. و`deploy/media/Dockerfile` يستعمل `go install` بوسم إصدار (حماية go.sum الافتراضية قائمة).
- الحل الجذري: التحقق من بصمة مفتاح Docker المنشورة، وتثبيت إصدارات docker-ce، والتحقق من توقيع AWS CLI (ملف `.sig` ومفتاح AWS المنشور) أو sha256 مثبت في الملف.
- الدليل: `sed -n 235,245p deploy/aws/server.yaml` يعرض `curl -fsSL ... -o` متبوعًا بـ`install` بلا `sha256sum` ولا `gpg --verify`.
- إثبات الإغلاق: الأمر نفسه يعرض خطوة تحقق قبل التثبيت.
- المرحلة: P-RELEASE
- معيار القبول: لا ملف يُنزَّل ويُنفَّذ بصلاحية جذر في الإقلاع دون تحقق من بصمة أو توقيع.
