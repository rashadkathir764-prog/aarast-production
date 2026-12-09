/// The kind of service a name reads as ('hall', 'food', … or 'other'), for
/// its picture and for the examples a provider sees while writing about it.
/// Only a reading for the eye: which providers an item searches and where an
/// offer is filed come from the server (G40, `providerCategoryIds`), never
/// from these words.
String providerServiceKind(String name) {
  final source = _kindKey(name);
  if (source.isEmpty) return 'other';
  for (final (words, kind) in _serviceKinds) {
    if (words.any((word) => source.contains(_kindKey(word)))) return kind;
  }
  return 'other';
}

const _serviceKinds = <(List<String>, String)>[
  (['صالة', 'صالات', 'قاعة', 'قاعات', 'hall', 'venue'], 'hall'),
  (
    ['غداء', 'عشاء', 'ضيافة', 'بوفيه', 'تموين', 'وجبات', 'ماء', 'cater'],
    'food',
  ),
  (
    ['تصوير', 'مصور', 'فيديو', 'كاميرا', 'استوديو', 'عدسة', 'photo', 'video'],
    'photo',
  ),
  (['كوشة', 'ديكور', 'ورد', 'زفة', 'decor'], 'decor'),
  (
    ['فنان', 'فرقة', 'منشد', 'مزمار', 'مبرع', 'ديجي', 'dj', 'music', 'ترفيه'],
    'music',
  ),
  (['فستان', 'أزياء', 'ملابس', 'ملبوسات', 'بدلة', 'dress'], 'attire'),
  (['صالون', 'مكياج', 'تجميل', 'كوافير', 'beauty', 'salon'], 'beauty'),
  (['قات', 'مقوت', 'qat'], 'qat'),
  (['بخور', 'عطور', 'عطر', 'perfume'], 'perfume'),
  (['نقش', 'نقاش', 'حناء', 'مزين', 'henna'], 'henna'),
];

String _kindKey(String value) => value
    .trim()
    .toLowerCase()
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .replaceAll(RegExp(r'[ً-ْـ]'), '');
