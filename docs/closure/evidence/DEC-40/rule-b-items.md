# بنود القاعدة B في DEC-40

- التاريخ: 2026-11-30. العدد: 111 بندًا.
- التعريف: بند في `docs/closure/registry/*.md` فيه عبارة «لا سجل للحفظ الذي بُنيت منه نسخة التطبيق الموزعة»، وحالة إنتاجه «لم يُتحقق منها» بسبب القاعدة B (`status-rule.md` القاعدة B).
- الطريقة: سكربت قراءة يقسم كل ملف في `registry/` على عناوين `### <المعرّف>:`، ويعدّ البند الذي يحمل نصه العبارة، ثم يقرأ سطر `- حالة الإنتاج:` فيه. النتيجة: 111 بندًا فيها العبارة، و111 منها حالة إنتاجها «لم يُتحقق منها»، ولا بند خرج عن ذلك.
- التوزيع بحسب الملف: `archive.md` 96، و`new.md` 13، و`mob.md` 1، و`status.md` 1 (المجموع 111).
- كان العدد 109 عند كتابة DEC-40، ثم أضاف حفظ `27c7b103` البندين NEW-922 وNEW-923 فصار 111.
- لإعادة العدّ: أي تغيير لاحق في السجل يُعاد عدّه بالطريقة نفسها قبل ذكر رقم في DEC-40.

## القائمة

Q-10 Q-12 Q-18 Q-21 Q-26 Q-27 RA-BE-129 RA-BE-155 RA-MO-04 RA-MO-109 RA-MO-111 RA-MO-116 RA-MO-117 RA-MO-119 RA-MO-121 RA-MO-127 RA-MO-129 RA-MO-13 RA-MO-134 RA-MO-136 RA-MO-142 RA-MO-163 RA-MO-165 RA-MO-168 RA-MO-171 RA-MO-179 RA-MO-193 RA-MO-195 RA-MO-20 RA-MO-227 RA-MO-231 RA-MO-238 RA-MO-239 RA-MO-24 RA-MO-262 RA-MO-263 RA-MO-264 RA-MO-265 RA-MO-270 RA-MO-274 RA-MO-279 RA-MO-287 RA-MO-288 RA-MO-29 RA-MO-291 RA-MO-292 RA-MO-30 RA-MO-301 RA-MO-302 RA-MO-305 RA-MO-310 RA-MO-312 RA-MO-313 RA-MO-314 RA-MO-315 RA-MO-317 RA-MO-321 RA-MO-322 RA-MO-324 RA-MO-326 RA-MO-331 RA-MO-336 RA-MO-338 RA-MO-339 RA-MO-34 RA-MO-343 RA-MO-344 RA-MO-357 RA-MO-361 RA-MO-38 RA-MO-40 RA-MO-41 RA-MO-64 RA-MO-87 RA-MO-89 RA-MO-91 RA-MO-96 RA-MO-98 RA-ST-09 RA-TS-23 Q-57 Q-61 J1-15 Q-8 Q-13 Q-17 Q-19 Q-20 Q-23 RA-MO-102 RA-MO-135 RA-MO-143 RA-MO-146 RA-MO-209 RA-MO-311 RA-OP-30 UI-03 NEW-875 NEW-876 NEW-877 NEW-878 NEW-879 NEW-880 NEW-881 NEW-882 NEW-884 NEW-885 NEW-920 NEW-922 NEW-923 STATUS-07
