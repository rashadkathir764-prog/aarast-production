// Every route of the groom's plan opens with something to read.
// Run: see docs/qa/JOURNEY_WALKS.md («إعادة التشغيل»).
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/route_sweep.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'every route of the groom opens with something to read',
    (tester) => runRouteSweep(
      tester,
      journey: 'route_sweep',
      phone: '+967777000101',
      plan: 'عرس محمد',
      sweepIds: const String.fromEnvironment('AARAST_SWEEP_IDS'),
    ),
    timeout: const Timeout(Duration(minutes: 15)),
  );
}
