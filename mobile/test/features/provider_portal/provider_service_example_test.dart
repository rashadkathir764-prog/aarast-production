import 'package:aarast_mobile/core/l10n/aarast_text.dart';
import 'package:aarast_mobile/features/marketplace/marketplace_api.dart';
import 'package:aarast_mobile/features/marketplace/widgets/provider_board_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons/lucide_icons.dart';

// Rashad 2026-12-06: an example must fit what the user is doing. The
// provider application's service examples follow the chosen category, from
// the same reading of the category's name that picks its picture.
void main() {
  test('a hall is shown a hall example, not a photographer\'s', () {
    final kind = providerServiceKind('قاعات الأفراح');
    expect(kind, 'hall');
    expect(aarastText.providerServiceNameExample(kind), contains('قاعة'));
    expect(
      aarastText.providerServiceIncludesExample(kind),
      isNot(contains('صورة')),
    );
  });

  test('a photographer keeps the photo example', () {
    final kind = providerServiceKind('تصوير');
    expect(
      aarastText.providerServiceNameExample(kind),
      'مثلًا: صور وفيديو للزفاف',
    );
  });

  test('an unknown or unpicked category gets a neutral example', () {
    expect(providerServiceKind(''), 'other');
    expect(providerServiceKind('خدمة جديدة'), 'other');
    expect(
      aarastText.providerServiceNameExample('other'),
      isNot(contains('صور')),
    );
  });

  test('the picture still follows the same reading', () {
    expect(providerServiceIcon('قاعة'), LucideIcons.building2);
    expect(providerServiceIcon('مصور'), LucideIcons.camera);
    expect(providerServiceIcon('شيء آخر'), LucideIcons.store);
  });
}
