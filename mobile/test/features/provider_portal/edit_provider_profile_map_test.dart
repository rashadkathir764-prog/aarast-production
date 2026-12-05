import 'package:aarast_mobile/core/maps/map_pin.dart';
import 'package:aarast_mobile/core/maps/map_tiles.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/routing/app_router.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/features/marketplace/data/marketplace_api.dart';
import 'package:aarast_mobile/features/marketplace/models/marketplace_models.dart';
import 'package:aarast_mobile/features/marketplace/providers/marketplace_provider.dart';
import 'package:aarast_mobile/features/provider_portal/providers/provider_dashboard_provider.dart';
import 'package:aarast_mobile/features/provider_portal/screens/edit_provider_profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_map_tiles.dart';

// D181 (L1): the provider picks his place on the map in his profile edit,
// beside his typed address (which the edit did not have). The pin goes to
// the server's latitude and longitude, live like the address (RA-BE-152
// holds only the name, logo, cover, city and category for review). With no
// map tiles in the build (D184) the map is not offered and the address
// stays.

void main() {
  tearDown(AarastMapTiles.resetForTest);

  testWidgets('without map tiles: his address is there, no map', (
    tester,
  ) async {
    final api = _ProfileApi(address: 'حدة، جوار جامع النور');
    await _pump(tester, api);

    expect(find.byKey(const ValueKey('provider-profile-address')), findsOne);
    expect(find.text('حدة، جوار جامع النور'), findsOne);
    expect(find.byKey(const ValueKey('map-pin-field')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('he picks his place on the map and saves it with his address', (
    tester,
  ) async {
    _tilesOn();
    final api = _ProfileApi();
    await _pump(tester, api);

    await tester.enterText(
      find.byKey(const ValueKey('provider-profile-address')),
      'شارع تعز، جوار جامع النور',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('map-pin-field')));
    await tester.tap(find.byKey(const ValueKey('map-pin-field')));
    await tester.pumpAndSettle();
    expect(find.text('حدّد المكان'), findsOne);
    expect(find.text('© MapTiler © OpenStreetMap contributors'), findsOne);

    await tester.tap(find.byKey(const ValueKey('map-pin-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('محدد على الخريطة'), findsOne);

    await tester.tap(find.text('حفظ التعديلات'));
    await tester.pumpAndSettle();

    expect(api.saves, hasLength(1));
    final saved = api.saves.single;
    expect(saved.address, 'شارع تعز، جوار جامع النور');
    expect(saved.setsPin, isTrue);
    expect(saved.pin, const MapPin(15.369445, 44.191006));
  });

  testWidgets('he takes his pin away: both coordinates are cleared', (
    tester,
  ) async {
    _tilesOn();
    final api = _ProfileApi(pin: const MapPin(15.35, 44.2));
    await _pump(tester, api);

    expect(find.text('محدد على الخريطة'), findsOne);
    await tester.ensureVisible(find.byKey(const ValueKey('map-pin-remove')));
    await tester.tap(find.byKey(const ValueKey('map-pin-remove')));
    await tester.pump();
    expect(find.text('حدّد على الخريطة'), findsOne);

    await tester.tap(find.text('حفظ التعديلات'));
    await tester.pumpAndSettle();
    expect(api.saves.single.setsPin, isTrue);
    expect(api.saves.single.pin, isNull);
  });

  testWidgets('an address and a pin he did not touch are not sent', (
    tester,
  ) async {
    _tilesOn();
    final api = _ProfileApi(
      address: 'حدة',
      pin: const MapPin(15.35, 44.2),
    );
    await _pump(tester, api);

    await tester.enterText(
      find.widgetWithText(TextField, 'قاعة الندى').first,
      'قاعة الندى الكبرى',
    );
    await tester.tap(find.text('حفظ التعديلات'));
    await tester.pumpAndSettle();

    final saved = api.saves.single;
    expect(saved.businessName, 'قاعة الندى الكبرى');
    expect(saved.address, isNull);
    expect(saved.setsPin, isFalse);
  });

  test('his profile reads the server\'s coordinates as one pin', () {
    final profile = ProviderDashboardProfile.fromJson({
      'id': 'p',
      'businessName': 'x',
      'status': 'ACTIVE',
      'latitude': '15.3694450',
      'longitude': '44.1910060',
    });
    expect(profile.pin, const MapPin(15.369445, 44.191006));
    expect(
      ProviderDashboardProfile.fromJson({
        'id': 'p',
        'businessName': 'x',
        'status': 'ACTIVE',
        'latitude': '15.3',
        'longitude': null,
      }).pin,
      isNull,
    );
  });
}

void _tilesOn() {
  AarastMapTiles.urlOverride = 'https://tiles.example.test/{z}/{x}/{y}.png';
  AarastMapTiles.attributionOverride = '© MapTiler © OpenStreetMap contributors';
  AarastMapTiles.tileProviderOverride = FakeMapTiles();
}

Future<void> _pump(WidgetTester tester, _ProfileApi api) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 1600);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'aarast_access_token': 'token'});
  final preferences = await SharedPreferences.getInstance();
  final dashboard = ProviderDashboardProvider(api);
  await dashboard.loadDashboard();
  final router = GoRouter(
    initialLocation: '/edit',
    routes: [
      GoRoute(
        path: '/edit',
        builder: (_, _) => const EditProviderProfileScreen(),
      ),
      GoRoute(
        path: AppRouter.providerDashboard,
        builder: (_, _) => const Text('لوحة المزوّد'),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuthStorage>.value(value: AuthStorage(preferences)),
        ChangeNotifierProvider<ProviderDashboardProvider>.value(
          value: dashboard,
        ),
        ChangeNotifierProvider<ProviderMarketplaceProvider>(
          create: (_) => ProviderMarketplaceProvider(_CitiesApi()),
        ),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _Save {
  _Save({
    required this.businessName,
    required this.address,
    required this.setsPin,
    required this.pin,
  });

  final String? businessName;
  final String? address;
  final bool setsPin;
  final MapPin? pin;
}

class _ProfileApi extends ProviderDashboardApi {
  _ProfileApi({this.address, this.pin})
    : super(ApiClient(tokenProvider: () async => null));

  final String? address;
  final MapPin? pin;
  final saves = <_Save>[];

  ProviderDashboardProfile get _profile => ProviderDashboardProfile(
    id: 'provider-1',
    businessName: 'قاعة الندى',
    status: 'PENDING',
    ratingAverage: 0,
    ratingCount: 0,
    cityId: 'city-sanaa',
    phone: '+967773210455',
    address: address,
    pin: pin,
  );

  @override
  Future<ProviderDashboardProfile?> cachedProfile() async => null;

  @override
  Future<ProviderDashboardProfile> getProfile() async => _profile;

  @override
  Future<List<MarketplaceService>> getServices() async => const [];

  @override
  Future<ProviderDashboardProfile> updateProfile({
    String? businessName,
    String? phone,
    String? cityId,
    String? description,
    String? logoUrl,
    String? coverUrl,
    String? address,
    bool setsPin = false,
    MapPin? pin,
  }) async {
    saves.add(
      _Save(
        businessName: businessName,
        address: address,
        setsPin: setsPin,
        pin: pin,
      ),
    );
    return _profile;
  }
}

class _CitiesApi extends MarketplaceApi {
  _CitiesApi() : super(ApiClient(tokenProvider: () async => null));

  @override
  Future<List<MarketplaceCity>> getCities() async => const [
    MarketplaceCity(id: 'city-sanaa', nameAr: 'صنعاء'),
  ];

  @override
  Future<List<ProviderCategory>> getCategories() async => const [
    ProviderCategory(id: 'halls', nameAr: 'قاعات'),
  ];
}
