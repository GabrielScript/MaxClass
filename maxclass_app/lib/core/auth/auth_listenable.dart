import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Notifica o GoRouter quando o estado de autenticação muda (ex: logout forçado).
/// Usado como [refreshListenable] no GoRouter para disparar re-avaliação de redirect.
class AuthListenable extends ChangeNotifier {
  void notifyLoggedOut() => notifyListeners();
}

final authListenableProvider = Provider<AuthListenable>((ref) => AuthListenable());
