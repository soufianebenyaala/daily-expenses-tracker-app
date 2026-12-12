import 'package:connectivity_plus/connectivity_plus.dart';

/// Reports whether the device has a network connection. Being "online"
/// only means a request may work; sync still handles failures (spec 5).
abstract interface class ConnectivitySource {
  Stream<bool> watch();
}

class PlatformConnectivitySource implements ConnectivitySource {
  PlatformConnectivitySource([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  static bool _online(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  @override
  Stream<bool> watch() async* {
    try {
      yield _online(await _connectivity.checkConnectivity());
    } on Object {
      yield true; // Unknown: assume online and let requests decide.
    }
    yield* _connectivity.onConnectivityChanged.map(_online);
  }
}
