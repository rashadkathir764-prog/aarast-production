import 'package:aarast_mobile/features/marketplace/models/marketplace_models.dart';
import 'package:aarast_mobile/features/marketplace/widgets/provider_result_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// D179-3 (P3): a provider with several work photos shows them on his card.
// The full-width card (a chosen category) swipes between them with dots;
// a shelf card, which itself scrolls sideways, shows the dots only (a swipe
// inside it would fight the shelf). One photo, or none, has no dots.

ProviderCardFacts _facts(List<String> photos) => ProviderCardFacts(
  id: 'p1',
  name: 'قاعة سبأ',
  verified: false,
  ratingAverage: 0,
  ratingCount: 0,
  ratingKind: ProviderRatingKind.values.first,
  featured: false,
  photoUrl: photos.isEmpty ? null : photos.first,
  photoUrls: photos,
);

Future<void> _pump(
  WidgetTester tester,
  List<String> photos, {
  bool swipe = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: SizedBox(
            width: 360,
            child: ProviderShelfCard(
              facts: _facts(photos),
              isFavorite: false,
              onFavorite: () {},
              onOpen: () {},
              boxed: true,
              swipePhotos: swipe,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Finder _dot(int index, {required bool active}) => find.byKey(
  ValueKey('provider-card-photo-dot-$index-${active ? 'on' : 'off'}'),
);

void main() {
  test('the card reads its photos, and an older server\'s one photo', () {
    final many = MarketplaceProvider.fromJson({
      'id': 'p1',
      'businessName': 'قاعة سبأ',
      'cardPhotoUrl': 'a.jpg',
      'cardPhotoUrls': ['a.jpg', 'b.jpg', 'c.jpg'],
    });
    expect(many.cardPhotoUrls, ['a.jpg', 'b.jpg', 'c.jpg']);
    final older = MarketplaceProvider.fromJson({
      'id': 'p1',
      'businessName': 'قاعة سبأ',
      'cardPhotoUrl': 'a.jpg',
    });
    expect(older.cardPhotoUrls, ['a.jpg']);
  });

  testWidgets('the full-width card swipes between his photos with dots', (
    tester,
  ) async {
    await _pump(tester, ['a.jpg', 'b.jpg', 'c.jpg'], swipe: true);
    expect(find.byType(PageView), findsOneWidget);
    expect(_dot(0, active: true), findsOneWidget);
    expect(_dot(1, active: false), findsOneWidget);
    expect(_dot(2, active: false), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(_dot(1, active: true), findsOneWidget);
    expect(_dot(0, active: false), findsOneWidget);
  });

  testWidgets('a shelf card shows the dots and does not swipe', (tester) async {
    await _pump(tester, ['a.jpg', 'b.jpg']);
    expect(find.byType(PageView), findsNothing);
    expect(_dot(0, active: true), findsOneWidget);
    expect(_dot(1, active: false), findsOneWidget);
  });

  testWidgets('one photo has no dots', (tester) async {
    await _pump(tester, ['a.jpg'], swipe: true);
    expect(find.byType(PageView), findsNothing);
    expect(_dot(0, active: true), findsNothing);
  });

  testWidgets('the dots stay inside the picture at text 1.3', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(tester, [
      'a.jpg',
      'b.jpg',
      'c.jpg',
      'd.jpg',
      'e.jpg',
    ], swipe: true);
    final picture = tester.getRect(find.byType(PageView));
    for (var i = 0; i < 5; i++) {
      final dot = tester.getRect(
        find.byKey(
          ValueKey('provider-card-photo-dot-$i-${i == 0 ? 'on' : 'off'}'),
        ),
      );
      expect(picture.contains(dot.center), isTrue, reason: 'dot $i');
    }
    expect(tester.takeException(), isNull);
  });
}
