// Every route the groom has, the bride has (Rashad 2026-12-06): the same
// list, signed in as سلمى in her own plan with its own ids.
// Run: see docs/qa/JOURNEY_WALKS.md («إعادة التشغيل»).
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/route_sweep.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'every route of the bride opens with something to read',
    (tester) => runRouteSweep(
      tester,
      journey: 'route_sweep_bride',
      phone: '+967777000102',
      plan: 'عرس سلمى',
      sweepIds: const String.fromEnvironment('AARAST_SWEEP_IDS_BRIDE'),
    ),
    timeout: const Timeout(Duration(minutes: 15)),
  );
}
