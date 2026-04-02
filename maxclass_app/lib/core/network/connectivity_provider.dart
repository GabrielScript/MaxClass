import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provider que emite o estado de conectividade em tempo real.
/// true = online, false = offline.
final connectivityProvider = StreamProvider<bool>((ref) {
  final connectivity = Connectivity();

  // Stream de mudanças
  final controller = StreamController<bool>();

  // Estado inicial
  connectivity.checkConnectivity().then((results) {
    controller.add(_isConnected(results));
  });

  // Ouvir mudanças
  final subscription = connectivity.onConnectivityChanged.listen((results) {
    controller.add(_isConnected(results));
  });

  ref.onDispose(() {
    subscription.cancel();
    controller.close();
  });

  return controller.stream;
});

bool _isConnected(List<ConnectivityResult> results) {
  return results.any((r) =>
      r == ConnectivityResult.mobile ||
      r == ConnectivityResult.wifi ||
      r == ConnectivityResult.ethernet);
}

/// Provider simples para checar conectividade uma vez (para guards).
final isOnlineProvider = FutureProvider<bool>((ref) async {
  final results = await Connectivity().checkConnectivity();
  return _isConnected(results);
});
