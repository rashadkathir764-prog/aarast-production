import 'package:integration_test/integration_test_driver.dart';

// The walks write their evidence on the device and report every failed step
// through IntegrationTestWidgetsFlutterBinding.
Future<void> main() => integrationDriver(responseDataCallback: null);
