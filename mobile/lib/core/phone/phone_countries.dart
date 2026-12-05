/// D158: the countries the phone field offers, Yemen first, then the
/// countries Yemenis most live and work in. Data, not copy: country names,
/// like the place names (aarast_text_sources_test.dart `_dataFiles`). A
/// number of any other country is still typed with its own «+code».
class PhoneCountry {
  const PhoneCountry(this.name, this.dialCode);

  /// The country's name in Arabic.
  final String name;

  /// Its calling code without «+» («967»).
  final String dialCode;
}

const yemenPhoneCountry = PhoneCountry('اليمن', '967');

const phoneCountries = <PhoneCountry>[
  yemenPhoneCountry,
  PhoneCountry('السعودية', '966'),
  PhoneCountry('الإمارات', '971'),
  PhoneCountry('عُمان', '968'),
  PhoneCountry('قطر', '974'),
  PhoneCountry('الكويت', '965'),
  PhoneCountry('البحرين', '973'),
  PhoneCountry('مصر', '20'),
  PhoneCountry('الأردن', '962'),
  PhoneCountry('العراق', '964'),
  PhoneCountry('سوريا', '963'),
  PhoneCountry('لبنان', '961'),
  PhoneCountry('فلسطين', '970'),
  PhoneCountry('السودان', '249'),
  PhoneCountry('الصومال', '252'),
  PhoneCountry('جيبوتي', '253'),
  PhoneCountry('إثيوبيا', '251'),
  PhoneCountry('كينيا', '254'),
  PhoneCountry('ليبيا', '218'),
  PhoneCountry('تونس', '216'),
  PhoneCountry('الجزائر', '213'),
  PhoneCountry('المغرب', '212'),
  PhoneCountry('تركيا', '90'),
  PhoneCountry('ماليزيا', '60'),
  PhoneCountry('إندونيسيا', '62'),
  PhoneCountry('الهند', '91'),
  PhoneCountry('باكستان', '92'),
  PhoneCountry('الصين', '86'),
  PhoneCountry('المملكة المتحدة', '44'),
  PhoneCountry('ألمانيا', '49'),
  PhoneCountry('فرنسا', '33'),
  PhoneCountry('هولندا', '31'),
  PhoneCountry('السويد', '46'),
  PhoneCountry('الولايات المتحدة وكندا', '1'),
];

/// The country whose code [digits] (a number without «+») starts with,
/// the longest code first (so «+249…» is Sudan, not «+2…»); null when none
/// of the list's.
PhoneCountry? phoneCountryOf(String digits) {
  PhoneCountry? found;
  for (final country in phoneCountries) {
    if (digits.startsWith(country.dialCode) &&
        (found == null || country.dialCode.length > found.dialCode.length)) {
      found = country;
    }
  }
  return found;
}
