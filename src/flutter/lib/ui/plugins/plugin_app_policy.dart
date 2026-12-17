import '../../plugins/native/native_state.dart';
import '../../plugins/seams/seat_state.dart';

/// The phone doesn't negotiate native UI or inventory with a DSH Go bridge.
final appPluginOverrides = [
  nativeBridgeProvider.overrideWithValue(null),
  bridgeInventoryProvider.overrideWith((ref) async => null),
];
