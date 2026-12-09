import 'package:aarast_mobile/features/marketplace/widgets/provider_board_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons/lucide_icons.dart';

// NEW-986: every conversation row drew the same shop icon; the row reads
// its kind from the service asked for, else from the provider's name.
void main() {
  test('the service asked for names the kind first', () {
    expect(
      providerConversationIcon('صور وفيديو', 'قاعة سبأ'),
      LucideIcons.camera,
    );
  });

  test('without a service, the provider\'s own name', () {
    expect(providerConversationIcon(null, 'قاعة سبأ'), LucideIcons.building2);
    expect(providerConversationIcon(null, 'قات الريان'), LucideIcons.leaf);
    expect(providerConversationIcon(null, 'عدسة سبأ'), LucideIcons.camera);
    expect(
      providerConversationIcon(null, 'استوديو ضوء صنعاء'),
      LucideIcons.camera,
    );
  });

  test('a name that says no kind keeps the shop', () {
    expect(providerConversationIcon(null, 'بيت الفرح'), LucideIcons.store);
  });
}
