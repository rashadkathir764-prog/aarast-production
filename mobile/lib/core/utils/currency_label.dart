/// تحويل رمز العملة القادم من الخادم إلى تسمية عربية معروضة.
/// لا يجب أن يظهر "YER" أو رموز إنجليزية في واجهة عربية-أولًا.
const defaultCurrencyCode = 'YER';

/// خيارات العملة المدعومة في نماذج الخطة والميزانية (شرائح اختيار).
const weddingCurrencyOptions = <(String, String)>[
  ('YER', 'ريال يمني'),
  ('SAR', 'ريال سعودي'),
  ('USD', 'دولار أمريكي'),
];

/// D195: [raw] when it is one of the product's three currencies, else
/// [fallback] (a kept draft from before, or a value the app does not know).
String knownCurrencyOr(Object? raw, String fallback) {
  final code = raw?.toString().trim().toUpperCase();
  return weddingCurrencyOptions.any((option) => option.$1 == code)
      ? code!
      : fallback;
}

String currencyLabelAr(String? code) {
  final normalized = code?.trim().toUpperCase();
  return switch (normalized) {
    null || '' || 'YER' || 'YR' => 'ر.ي',
    'SAR' => 'ر.س',
    'USD' => 'دولار',
    'EUR' => 'يورو',
    _ => code!.trim(),
  };
}

/// اسم العملة الكامل لقارئات الشاشة والنصوص التفسيرية.
String currencySpokenLabelAr(String? code) {
  final normalized = code?.trim().toUpperCase();
  return switch (normalized) {
    null || '' || 'YER' || 'YR' => 'ريال يمني',
    'SAR' => 'ريال سعودي',
    'USD' => 'دولار أمريكي',
    'EUR' => 'يورو',
    _ => code!.trim(),
  };
}

String currencyCodeFromDisplayInput(String? value) {
  final normalized = value?.trim().toUpperCase();
  return switch (normalized) {
    null || '' || 'ر.ي' || 'YER' || 'YR' => defaultCurrencyCode,
    'ر.س' || 'SAR' => 'SAR',
    'دولار' || 'USD' => 'USD',
    'يورو' || 'EUR' => 'EUR',
    _ => normalized,
  };
}
