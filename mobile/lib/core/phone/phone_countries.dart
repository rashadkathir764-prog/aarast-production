/// D158 / D194: every country the phone field offers. The Arab countries
/// first (Yemen at the top), then the ones Yemenis most live and work in,
/// then every other country by its Arabic name. Data, not copy: country
/// names, like the place names (aarast_text_sources_test.dart
/// `_dataFiles`). The server checks the number against its country
/// (libphonenumber), so a code missing here can still be typed with «+».
class PhoneCountry {
  const PhoneCountry(this.name, this.dialCode, this.iso);

  /// The country's name in Arabic.
  final String name;

  /// Its calling code without «+» («967»).
  final String dialCode;

  /// Its two-letter code («YE»): several countries share a calling code
  /// (America and Canada «+1»), so this is what tells them apart.
  final String iso;
}

const yemenPhoneCountry = PhoneCountry('اليمن', '967', 'YE');

const phoneCountries = <PhoneCountry>[
  yemenPhoneCountry,
  PhoneCountry('السعودية', '966', 'SA'),
  PhoneCountry('الإمارات', '971', 'AE'),
  PhoneCountry('عُمان', '968', 'OM'),
  PhoneCountry('قطر', '974', 'QA'),
  PhoneCountry('الكويت', '965', 'KW'),
  PhoneCountry('البحرين', '973', 'BH'),
  PhoneCountry('مصر', '20', 'EG'),
  PhoneCountry('الأردن', '962', 'JO'),
  PhoneCountry('العراق', '964', 'IQ'),
  PhoneCountry('سوريا', '963', 'SY'),
  PhoneCountry('لبنان', '961', 'LB'),
  PhoneCountry('فلسطين', '970', 'PS'),
  PhoneCountry('السودان', '249', 'SD'),
  PhoneCountry('الصومال', '252', 'SO'),
  PhoneCountry('جيبوتي', '253', 'DJ'),
  PhoneCountry('ليبيا', '218', 'LY'),
  PhoneCountry('تونس', '216', 'TN'),
  PhoneCountry('الجزائر', '213', 'DZ'),
  PhoneCountry('المغرب', '212', 'MA'),
  PhoneCountry('موريتانيا', '222', 'MR'),
  PhoneCountry('جزر القمر', '269', 'KM'),
  PhoneCountry('إثيوبيا', '251', 'ET'),
  PhoneCountry('كينيا', '254', 'KE'),
  PhoneCountry('تركيا', '90', 'TR'),
  PhoneCountry('ماليزيا', '60', 'MY'),
  PhoneCountry('إندونيسيا', '62', 'ID'),
  PhoneCountry('الهند', '91', 'IN'),
  PhoneCountry('باكستان', '92', 'PK'),
  PhoneCountry('الصين', '86', 'CN'),
  PhoneCountry('المملكة المتحدة', '44', 'GB'),
  PhoneCountry('ألمانيا', '49', 'DE'),
  PhoneCountry('فرنسا', '33', 'FR'),
  PhoneCountry('هولندا', '31', 'NL'),
  PhoneCountry('السويد', '46', 'SE'),
  PhoneCountry('الولايات المتحدة', '1', 'US'),
  PhoneCountry('كندا', '1', 'CA'),
  // Every other country, by its Arabic name.
  PhoneCountry('آيسلندا', '354', 'IS'),
  PhoneCountry('أذربيجان', '994', 'AZ'),
  PhoneCountry('أرمينيا', '374', 'AM'),
  PhoneCountry('أروبا', '297', 'AW'),
  PhoneCountry('إريتريا', '291', 'ER'),
  PhoneCountry('إسبانيا', '34', 'ES'),
  PhoneCountry('أستراليا', '61', 'AU'),
  PhoneCountry('إستونيا', '372', 'EE'),
  PhoneCountry('إسواتيني', '268', 'SZ'),
  PhoneCountry('أفغانستان', '93', 'AF'),
  PhoneCountry('الأرجنتين', '54', 'AR'),
  PhoneCountry('الإقليم البريطاني في المحيط الهندي', '246', 'IO'),
  PhoneCountry('الإكوادور', '593', 'EC'),
  PhoneCountry('ألبانيا', '355', 'AL'),
  PhoneCountry('البرازيل', '55', 'BR'),
  PhoneCountry('البرتغال', '351', 'PT'),
  PhoneCountry('البوسنة والهرسك', '387', 'BA'),
  PhoneCountry('التشيك', '420', 'CZ'),
  PhoneCountry('الجبل الأسود', '382', 'ME'),
  PhoneCountry('الدانمرك', '45', 'DK'),
  PhoneCountry('الرأس الأخضر', '238', 'CV'),
  PhoneCountry('السلفادور', '503', 'SV'),
  PhoneCountry('السنغال', '221', 'SN'),
  PhoneCountry('الغابون', '241', 'GA'),
  PhoneCountry('الفاتيكان', '39', 'VA'),
  PhoneCountry('الفلبين', '63', 'PH'),
  PhoneCountry('الكاميرون', '237', 'CM'),
  PhoneCountry('الكونغو - برازافيل', '242', 'CG'),
  PhoneCountry('الكونغو - كينشاسا', '243', 'CD'),
  PhoneCountry('المكسيك', '52', 'MX'),
  PhoneCountry('النرويج', '47', 'NO'),
  PhoneCountry('النمسا', '43', 'AT'),
  PhoneCountry('النيجر', '227', 'NE'),
  PhoneCountry('اليابان', '81', 'JP'),
  PhoneCountry('اليونان', '30', 'GR'),
  PhoneCountry('أنتيغوا وبربودا', '1', 'AG'),
  PhoneCountry('أندورا', '376', 'AD'),
  PhoneCountry('أنغولا', '244', 'AO'),
  PhoneCountry('أنغويلا', '1', 'AI'),
  PhoneCountry('أورغواي', '598', 'UY'),
  PhoneCountry('أوزبكستان', '998', 'UZ'),
  PhoneCountry('أوغندا', '256', 'UG'),
  PhoneCountry('أوكرانيا', '380', 'UA'),
  PhoneCountry('إيران', '98', 'IR'),
  PhoneCountry('أيرلندا', '353', 'IE'),
  PhoneCountry('إيطاليا', '39', 'IT'),
  PhoneCountry('بابوا غينيا الجديدة', '675', 'PG'),
  PhoneCountry('باراغواي', '595', 'PY'),
  PhoneCountry('بالاو', '680', 'PW'),
  PhoneCountry('بربادوس', '1', 'BB'),
  PhoneCountry('برمودا', '1', 'BM'),
  PhoneCountry('بروناي', '673', 'BN'),
  PhoneCountry('بلجيكا', '32', 'BE'),
  PhoneCountry('بلغاريا', '359', 'BG'),
  PhoneCountry('بليز', '501', 'BZ'),
  PhoneCountry('بنغلاديش', '880', 'BD'),
  PhoneCountry('بنما', '507', 'PA'),
  PhoneCountry('بنين', '229', 'BJ'),
  PhoneCountry('بوتان', '975', 'BT'),
  PhoneCountry('بوتسوانا', '267', 'BW'),
  PhoneCountry('بورتوريكو', '1', 'PR'),
  PhoneCountry('بوركينا فاسو', '226', 'BF'),
  PhoneCountry('بوروندي', '257', 'BI'),
  PhoneCountry('بولندا', '48', 'PL'),
  PhoneCountry('بوليفيا', '591', 'BO'),
  PhoneCountry('بولينيزيا الفرنسية', '689', 'PF'),
  PhoneCountry('بيرو', '51', 'PE'),
  PhoneCountry('بيلاروس', '375', 'BY'),
  PhoneCountry('تايلاند', '66', 'TH'),
  PhoneCountry('تايوان', '886', 'TW'),
  PhoneCountry('تركمانستان', '993', 'TM'),
  PhoneCountry('تريستان دا كونا', '290', 'TA'),
  PhoneCountry('ترينيداد وتوباغو', '1', 'TT'),
  PhoneCountry('تشاد', '235', 'TD'),
  PhoneCountry('تشيلي', '56', 'CL'),
  PhoneCountry('تنزانيا', '255', 'TZ'),
  PhoneCountry('توغو', '228', 'TG'),
  PhoneCountry('توفالو', '688', 'TV'),
  PhoneCountry('توكيلاو', '690', 'TK'),
  PhoneCountry('تونغا', '676', 'TO'),
  PhoneCountry('تيمور - ليشتي', '670', 'TL'),
  PhoneCountry('جامايكا', '1', 'JM'),
  PhoneCountry('جبل طارق', '350', 'GI'),
  PhoneCountry('جزر آلاند', '358', 'AX'),
  PhoneCountry('جزر البهاما', '1', 'BS'),
  PhoneCountry('جزر المارتينيك', '596', 'MQ'),
  PhoneCountry('جزر المالديف', '960', 'MV'),
  PhoneCountry('جزر توركس وكايكوس', '1', 'TC'),
  PhoneCountry('جزر سليمان', '677', 'SB'),
  PhoneCountry('جزر فارو', '298', 'FO'),
  PhoneCountry('جزر فوكلاند', '500', 'FK'),
  PhoneCountry('جزر فيرجن الأمريكية', '1', 'VI'),
  PhoneCountry('جزر فيرجن البريطانية', '1', 'VG'),
  PhoneCountry('جزر كايمان', '1', 'KY'),
  PhoneCountry('جزر كوك', '682', 'CK'),
  PhoneCountry('جزر كوكوس (كيلينغ)', '61', 'CC'),
  PhoneCountry('جزر مارشال', '692', 'MH'),
  PhoneCountry('جزر ماريانا الشمالية', '1', 'MP'),
  PhoneCountry('جزر والس وفوتونا', '681', 'WF'),
  PhoneCountry('جزيرة أسينشيون', '247', 'AC'),
  PhoneCountry('جزيرة كريسماس', '61', 'CX'),
  PhoneCountry('جزيرة مان', '44', 'IM'),
  PhoneCountry('جزيرة نورفولك', '672', 'NF'),
  PhoneCountry('جمهورية أفريقيا الوسطى', '236', 'CF'),
  PhoneCountry('جمهورية الدومينيكان', '1', 'DO'),
  PhoneCountry('جنوب أفريقيا', '27', 'ZA'),
  PhoneCountry('جنوب السودان', '211', 'SS'),
  PhoneCountry('جورجيا', '995', 'GE'),
  PhoneCountry('جيرسي', '44', 'JE'),
  PhoneCountry('دومينيكا', '1', 'DM'),
  PhoneCountry('رواندا', '250', 'RW'),
  PhoneCountry('روسيا', '7', 'RU'),
  PhoneCountry('رومانيا', '40', 'RO'),
  PhoneCountry('روينيون', '262', 'RE'),
  PhoneCountry('زامبيا', '260', 'ZM'),
  PhoneCountry('زيمبابوي', '263', 'ZW'),
  PhoneCountry('ساحل العاج', '225', 'CI'),
  PhoneCountry('ساموا', '685', 'WS'),
  PhoneCountry('ساموا الأمريكية', '1', 'AS'),
  PhoneCountry('سان بارتليمي', '590', 'BL'),
  PhoneCountry('سان بيير ومكويلون', '508', 'PM'),
  PhoneCountry('سان مارتن', '590', 'MF'),
  PhoneCountry('سان مارينو', '378', 'SM'),
  PhoneCountry('سانت فنسنت وجزر غرينادين', '1', 'VC'),
  PhoneCountry('سانت كيتس ونيفيس', '1', 'KN'),
  PhoneCountry('سانت لوسيا', '1', 'LC'),
  PhoneCountry('سانت مارتن', '1', 'SX'),
  PhoneCountry('سانت هيلينا', '290', 'SH'),
  PhoneCountry('ساو تومي وبرينسيبي', '239', 'ST'),
  PhoneCountry('سريلانكا', '94', 'LK'),
  PhoneCountry('سفالبارد وجان ماين', '47', 'SJ'),
  PhoneCountry('سلوفاكيا', '421', 'SK'),
  PhoneCountry('سلوفينيا', '386', 'SI'),
  PhoneCountry('سنغافورة', '65', 'SG'),
  PhoneCountry('سورينام', '597', 'SR'),
  PhoneCountry('سويسرا', '41', 'CH'),
  PhoneCountry('سيراليون', '232', 'SL'),
  PhoneCountry('سيشل', '248', 'SC'),
  PhoneCountry('صربيا', '381', 'RS'),
  PhoneCountry('طاجيكستان', '992', 'TJ'),
  PhoneCountry('غامبيا', '220', 'GM'),
  PhoneCountry('غانا', '233', 'GH'),
  PhoneCountry('غرينادا', '1', 'GD'),
  PhoneCountry('غرينلاند', '299', 'GL'),
  PhoneCountry('غواتيمالا', '502', 'GT'),
  PhoneCountry('غوادلوب', '590', 'GP'),
  PhoneCountry('غوام', '1', 'GU'),
  PhoneCountry('غويانا الفرنسية', '594', 'GF'),
  PhoneCountry('غيانا', '592', 'GY'),
  PhoneCountry('غيرنزي', '44', 'GG'),
  PhoneCountry('غينيا', '224', 'GN'),
  PhoneCountry('غينيا الاستوائية', '240', 'GQ'),
  PhoneCountry('غينيا بيساو', '245', 'GW'),
  PhoneCountry('فانواتو', '678', 'VU'),
  PhoneCountry('فنزويلا', '58', 'VE'),
  PhoneCountry('فنلندا', '358', 'FI'),
  PhoneCountry('فيتنام', '84', 'VN'),
  PhoneCountry('فيجي', '679', 'FJ'),
  PhoneCountry('قبرص', '357', 'CY'),
  PhoneCountry('قيرغيزستان', '996', 'KG'),
  PhoneCountry('كازاخستان', '7', 'KZ'),
  PhoneCountry('كاليدونيا الجديدة', '687', 'NC'),
  PhoneCountry('كرواتيا', '385', 'HR'),
  PhoneCountry('كمبوديا', '855', 'KH'),
  PhoneCountry('كوبا', '53', 'CU'),
  PhoneCountry('كوراساو', '599', 'CW'),
  PhoneCountry('كوريا الجنوبية', '82', 'KR'),
  PhoneCountry('كوريا الشمالية', '850', 'KP'),
  PhoneCountry('كوستاريكا', '506', 'CR'),
  PhoneCountry('كوسوفو', '383', 'XK'),
  PhoneCountry('كولومبيا', '57', 'CO'),
  PhoneCountry('كيريباتي', '686', 'KI'),
  PhoneCountry('لاتفيا', '371', 'LV'),
  PhoneCountry('لاوس', '856', 'LA'),
  PhoneCountry('لوكسمبورغ', '352', 'LU'),
  PhoneCountry('ليبيريا', '231', 'LR'),
  PhoneCountry('ليتوانيا', '370', 'LT'),
  PhoneCountry('ليختنشتاين', '423', 'LI'),
  PhoneCountry('ليسوتو', '266', 'LS'),
  PhoneCountry('مالطا', '356', 'MT'),
  PhoneCountry('مالي', '223', 'ML'),
  PhoneCountry('مايوت', '262', 'YT'),
  PhoneCountry('مدغشقر', '261', 'MG'),
  PhoneCountry('مقدونيا الشمالية', '389', 'MK'),
  PhoneCountry('ملاوي', '265', 'MW'),
  PhoneCountry('منطقة ماكاو الإدارية الخاصة', '853', 'MO'),
  PhoneCountry('منغوليا', '976', 'MN'),
  PhoneCountry('موريشيوس', '230', 'MU'),
  PhoneCountry('موزمبيق', '258', 'MZ'),
  PhoneCountry('مولدوفا', '373', 'MD'),
  PhoneCountry('موناكو', '377', 'MC'),
  PhoneCountry('مونتسرات', '1', 'MS'),
  PhoneCountry('ميانمار (بورما)', '95', 'MM'),
  PhoneCountry('ميكرونيزيا', '691', 'FM'),
  PhoneCountry('ناميبيا', '264', 'NA'),
  PhoneCountry('ناورو', '674', 'NR'),
  PhoneCountry('نيبال', '977', 'NP'),
  PhoneCountry('نيجيريا', '234', 'NG'),
  PhoneCountry('نيكاراغوا', '505', 'NI'),
  PhoneCountry('نيوزيلندا', '64', 'NZ'),
  PhoneCountry('نيوي', '683', 'NU'),
  PhoneCountry('هايتي', '509', 'HT'),
  PhoneCountry('هندوراس', '504', 'HN'),
  PhoneCountry('هنغاريا', '36', 'HU'),
  PhoneCountry('هولندا الكاريبية', '599', 'BQ'),
  PhoneCountry('هونغ كونغ الصينية (منطقة إدارية خاصة)', '852', 'HK'),
];

/// For a calling code several countries share, the one a number with only
/// that code is read as (a number kept as «+1…» opens on America).
const _mainOfSharedCode = <String, String>{
  '1': 'US',
  '7': 'RU',
  '39': 'IT',
  '44': 'GB',
  '47': 'NO',
  '61': 'AU',
  '212': 'MA',
  '262': 'RE',
  '290': 'SH',
  '358': 'FI',
  '590': 'GP',
  '599': 'CW',
};

/// The country whose code [digits] (a number without «+») starts with,
/// the longest code first (so «+249…» is Sudan, not «+2…»), the main
/// country of a shared code; null when none of the list's.
PhoneCountry? phoneCountryOf(String digits) {
  PhoneCountry? found;
  for (final country in phoneCountries) {
    if (digits.startsWith(country.dialCode) &&
        (found == null || country.dialCode.length > found.dialCode.length)) {
      found = country;
    }
  }
  final main = _mainOfSharedCode[found?.dialCode];
  if (main == null) return found;
  return phoneCountries.firstWhere((country) => country.iso == main);
}

/// The countries whose name or code holds [query], in the list's order.
/// Alef forms, «ة» / «ه» and «ى» / «ي» match each other, and a code may
/// be typed with or without «+».
List<PhoneCountry> searchPhoneCountries(String query) {
  final wanted = _folded(query.trim());
  if (wanted.isEmpty) return phoneCountries;
  final digits = wanted.replaceAll(RegExp(r'^(\+|00)'), '');
  final isCode = RegExp(r'^\d+$').hasMatch(digits);
  return [
    for (final country in phoneCountries)
      if (isCode
          ? country.dialCode.startsWith(digits)
          : _folded(country.name).contains(wanted))
        country,
  ];
}

String _folded(String text) => text
    .replaceAll(RegExp('[\u064B-\u0652]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .replaceAllMapped(
      RegExp('[٠-٩]'),
      (m) => '${m[0]!.codeUnitAt(0) - 0x0660}',
    );
